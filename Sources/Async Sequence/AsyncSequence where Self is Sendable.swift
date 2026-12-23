#if !hasFeature(Embedded)

    import Async_Semaphore
    public import _Concurrency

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

        public func source<E: Swift.Error>(
            failure transform: @escaping @Sendable (Failure) -> E
        ) -> Async.Sequence.Source<Self, E> {
            Async.Sequence.Source(base: self, transform: transform)
        }

        public func switching<Segment: AsyncSequence & Sendable>(
            to transform: @escaping @Sendable (Element) async -> Segment
        ) -> Async.Sequence.Switch<Self, Segment>
        where Segment.Element: Sendable, Segment.Failure == Failure {
            Async.Sequence.Switch(base: self, transform: transform)
        }

        public func switched() -> Async.Sequence.Switch<Self, Element>
        where Element: AsyncSequence & Sendable, Element.Element: Sendable, Element.Failure == Failure {
            Async.Sequence.Switch(base: self) { $0 }
        }
    }

#endif
