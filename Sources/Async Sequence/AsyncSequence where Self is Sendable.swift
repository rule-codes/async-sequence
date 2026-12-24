#if !hasFeature(Embedded)

    import Async_Semaphore
    import _Concurrency

    extension AsyncSequence where Self: Sendable {

        func drain(
            at demand: Async.Semaphore,
            _ deliver: (Element) async -> Void,
            ended: () -> Void
        ) async -> Async.Sequence.Fault<Failure>? {
            var iterator = makeAsyncIterator()
            do throws(Failure) {
                while true {
                    do throws(Async.Semaphore.Error) { try await demand.wait() } catch {
                        if demand.isShutdown { return nil }
                    }
                    let element = try await iterator.next(isolation: #isolation)
                    if Task.isCancelled { return nil }
                    guard let element else { break }
                    await deliver(element)
                }
            } catch {
                return Async.Sequence.Fault(error: error, isOwn: !Task.isCancelled)
            }
            ended()
            return nil
        }
    }

#endif
