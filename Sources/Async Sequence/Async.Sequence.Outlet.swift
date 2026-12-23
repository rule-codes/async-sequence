#if !hasFeature(Embedded)

    import Async_Channel
    import Async_Semaphore
    import _Concurrency

    extension Async.Sequence {
        final class Outlet<Value: Sendable>: Sendable {
            let sender: Async.Channel<Signal<Value>?, Never>.Sender

            init(_ sender: consuming Async.Channel<Signal<Value>?, Never>.Sender) {
                self.sender = sender
            }
        }
    }

    extension Async.Sequence.Outlet {
        func offer(_ signal: Async.Sequence.Signal<Value>?) {
            _ = sender.offer(signal)
        }

        func forward<Source: AsyncSequence & Sendable>(
            _ source: Source,
            at demand: Async.Semaphore,
            _ value: @Sendable (Source.Element) async -> Value
        ) async -> Async.Sequence.Fault<Source.Failure>? {
            await source.drain(at: demand) { element in
                offer(.value(await value(element), demand))
            } ended: {
                offer(.end(demand))
            }
        }
    }

#endif
