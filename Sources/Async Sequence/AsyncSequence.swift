public import _Concurrency

extension AsyncSequence {

    @inlinable
    public func map<Output>(
        _ transform: @escaping (Element) -> Output
    ) -> Async.Sequence.Map<Self, Output> {
        Async.Sequence.Map(base: self, transform: .sync(transform))
    }

    @inlinable
    public func map<Output>(
        _ transform: @escaping (Element) async -> Output
    ) -> Async.Sequence.Map<Self, Output> {
        Async.Sequence.Map(base: self, transform: .async(transform))
    }

    @inlinable
    public func filter(
        _ isIncluded: @escaping (Element) -> Bool
    ) -> Async.Sequence.Filter<Self> {
        Async.Sequence.Filter(base: self, predicate: .sync(isIncluded))
    }

    @inlinable
    public func filter(
        _ isIncluded: @escaping (Element) async -> Bool
    ) -> Async.Sequence.Filter<Self> {
        Async.Sequence.Filter(base: self, predicate: .async(isIncluded))
    }

    @inlinable
    public func compactMap<Output>(
        _ transform: @escaping (Element) -> Output?
    ) -> Async.Sequence.CompactMap<Self, Output> {
        Async.Sequence.CompactMap(base: self, transform: .sync(transform))
    }

    @inlinable
    public func compactMap<Output>(
        _ transform: @escaping (Element) async -> Output?
    ) -> Async.Sequence.CompactMap<Self, Output> {
        Async.Sequence.CompactMap(base: self, transform: .async(transform))
    }

    @inlinable
    public func flatMap<Segment: AsyncSequence>(
        _ transform: @escaping (Element) -> Segment
    ) -> Async.Sequence.FlatMap<Self, Segment> {
        Async.Sequence.FlatMap(base: self, transform: .sync(transform))
    }

    @inlinable
    public func flatMap<Segment: AsyncSequence>(
        _ transform: @escaping (Element) async -> Segment
    ) -> Async.Sequence.FlatMap<Self, Segment> {
        Async.Sequence.FlatMap(base: self, transform: .async(transform))
    }
}
