#if !hasFeature(Embedded)

    import _Concurrency

    extension AsyncSequence where Self: Sendable {

        @inline(__always)
        func drain(
            _ deliver: (Element) async -> Void,
            ended: () -> Void
        ) async -> Failure? {
            await drain(at: Async.Sequence.Request?.none, deliver, ended: ended)
        }

        @inline(__always)
        func drain(
            at demand: (some Async.Sequence.Demand)?,
            _ deliver: (Element) async -> Void,
            ended: () -> Void
        ) async -> Failure? {
            var iterator = makeAsyncIterator()
            do throws(Failure) {
                while true {
                    if let demand, await !demand.granted() { return nil }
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
