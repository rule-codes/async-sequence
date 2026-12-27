#if !hasFeature(Embedded)

    import _Concurrency

    extension AsyncSequence where Self: Sendable {

        @inline(__always)
        func drain(
            at demand: Async.Sequence.Demand? = nil,
            _ deliver: (Element) async -> Void,
            ended: () -> Void
        ) async -> Failure? {
            var iterator = makeAsyncIterator()
            do throws(Failure) {
                while true {
                    if let demand, await !demand.permit.granted() { return nil }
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
