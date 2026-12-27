#if !hasFeature(Embedded)

    import _Concurrency

    extension Async.Sequence.Gather {
        struct Round<Timer: _Concurrency::Clock>: Sendable {
            let base: Base
            let limit: Async.Sequence.Limit<Timer>?
            let add: @Sendable (inout Output?, Base.Element) async -> Bool
        }
    }

    extension Async.Sequence.Gather.Round {
        typealias Tray = Async.Sequence.Gather<Base, Output>.Tray<Timer>

        @inline(__always)
        func start(
            into outlet: Async.Sequence.Outlet<Output, Base.Failure>,
            beside signals: @escaping @Sendable (Tray) -> Void = { _ in }
        ) {
            outlet.hold(
                Task {
                    let tray = Tray(limit: limit, add: add, outlet: outlet)
                    signals(tray)
                    if let limit {
                        outlet.hold(
                            Task {
                                await Self.time(tray, by: limit)
                                outlet.leave()
                            }
                        )
                    }
                    var isEnded = false
                    let error = await base.drain {
                        await tray.take($0)
                    } ended: {
                        isEnded = true
                    }
                    if isEnded || error != nil { await tray.end(error) }
                    outlet.leave()
                }
            )
        }

        static func time(_ tray: Tray, by limit: Async.Sequence.Limit<Timer>) async {
            while await tray.due.granted() {
                while let deadline = await tray.awaited() {
                    guard await limit.sleep(deadline) else { return }
                    await tray.ring()
                }
            }
        }
    }

#endif
