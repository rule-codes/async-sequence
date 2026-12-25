#if !hasFeature(Embedded)

    import Async_Semaphore
    import _Concurrency

    extension Async.Sequence.Gather {
        struct Round<Instant: InstantProtocol>: Sendable {
            let base: Base
            let limit: Async.Sequence.Limit<Instant>?
            let add: @Sendable (inout Output?, Base.Element) async -> Bool
        }
    }

    extension Async.Sequence.Gather.Round {
        typealias Tray = Async.Sequence.Gather<Base, Output>.Tray<Instant>

        func run(
            into outlet: Async.Sequence.Outlet<Output, Base.Failure>,
            signals: (@Sendable (Tray) async -> Bool)?
        ) async {
            let tray = Tray(limit: limit, add: add, outlet: outlet)
            await withTaskGroup(of: Bool.self) { group in
                group.addTask { [base] in
                    var isEnded = false
                    let error = await base.drain {
                        await tray.take($0)
                    } ended: {
                        isEnded = true
                    }
                    guard isEnded || error != nil else { return false }
                    await tray.end(error)
                    return true
                }
                if let signals { group.addTask { await signals(tray) } }
                if let limit {
                    group.addTask {
                        await Self.time(tray, by: limit)
                        return false
                    }
                }
                for await isOver in group where isOver { group.cancelAll() }
            }
        }

        static func time(_ tray: Tray, by limit: Async.Sequence.Limit<Instant>) async {
            do throws(Async.Semaphore.Error) { try await tray.due.wait() } catch { return }
            while true {
                do throws(Async.Semaphore.Error) { try await tray.due.wait() } catch { return }
                while let deadline = await tray.awaited() {
                    guard await limit.sleep(deadline) else { return }
                    await tray.ring()
                }
            }
        }
    }

#endif
