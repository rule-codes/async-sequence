#if !hasFeature(Embedded)

    import Async_Semaphore
    import _Concurrency

    extension AsyncSequence where Self: Sendable {

        func drain(
            at demand: Async.Semaphore? = nil,
            _ deliver: (Element) async -> Void,
            ended: () -> Void
        ) async -> Failure? {
            var iterator = makeAsyncIterator()
            do throws(Failure) {
                while true {
                    do throws(Async.Semaphore.Error) { try await demand?.wait() } catch { return nil }
                    let element = try await iterator.next(isolation: #isolation)
                    if Task.isCancelled { return nil }
                    guard let element else { break }
                    await deliver(element)
                }
            } catch {
                return Task.isCancelled ? nil : error
            }
            ended()
            return nil
        }
    }

#endif
