#if !hasFeature(Embedded)

    import Async_Channel
    import Async_Semaphore
    import _Concurrency

    extension Async.Sequence {
        final class Outlet<Value: Sendable, Failure: Swift.Error>: Sendable {
            let sender: Async.Channel<Signal<Value, Failure>, Never>.Sender

            init(_ sender: consuming Async.Channel<Signal<Value, Failure>, Never>.Sender) {
                self.sender = sender
            }
        }
    }

    extension Async.Sequence.Outlet {
        func offer(_ signal: Async.Sequence.Signal<Value, Failure>) {
            _ = sender.offer(signal)
        }

        func forward<Source: AsyncSequence & Sendable>(
            _ source: Source,
            at demand: Async.Semaphore,
            _ value: @Sendable (Source.Element) async -> Value
        ) async -> Source.Failure? {
            await source.drain(at: demand) { element in
                offer(.value(await value(element), demand))
            } ended: {
                offer(.end(demand))
            }
        }

        func join(_ sources: [@Sendable (Async.Sequence.Outlet<Value, Failure>) async -> Failure?]) async {
            await withTaskGroup(of: Failure?.self) { group in
                for source in sources { group.addTask { await source(self) } }
                for await case .some(let error) in group {
                    offer(.over(error))
                    group.cancelAll()
                }
            }
        }
    }

#endif
