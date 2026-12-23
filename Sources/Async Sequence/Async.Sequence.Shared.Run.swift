#if !hasFeature(Embedded)

    import Async_Broadcast
    import _Concurrency

    extension Async.Sequence.Shared {
        // swift-linter:disable:next domain nesting depth
        // REASON: a run of the source depends on the element and failure types of the shared sequence it is nested in.
        struct Run {
            let broadcast: Async.Broadcast<Base.Element, Base.Failure>

            var readers = 0

            var task: Task<Void, Never>?
        }
    }

    extension Async.Sequence.Shared.Run {
        mutating func start(_ base: Base) {
            guard task == nil else { return }
            task = Task { [broadcast] in
                do throws(Base.Failure) {
                    for try await element in base {
                        broadcast.send(element)
                        guard !Task.isCancelled else { break }
                    }
                    broadcast.finish()
                } catch {
                    broadcast.fail(error)
                }
            }
        }
    }

#endif
