#if !hasFeature(Embedded)

    public import Async_Sequence
    public import _Concurrency

    extension AsyncSequence where Self: Sendable {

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
