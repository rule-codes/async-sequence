public import _Concurrency

extension AsyncSequence where Failure == Never {

    @inlinable
    func failing<E: Swift.Error>() -> Async.Sequence.Failing<Self, E> {
        Async.Sequence.Failing(base: self) { (_: Never) -> E in }
    }

    @inlinable
    public func map<Output, E: Swift.Error>(
        _ transform: @escaping (Element) throws(E) -> Output
    ) -> Async.Sequence.Map<Async.Sequence.Failing<Self, E>, Output> {
        Async.Sequence.Map(base: failing(), transform: .syncThrowing(transform))
    }

    @inlinable
    public func map<Output, E: Swift.Error>(
        _ transform: @escaping (Element) async throws(E) -> Output
    ) -> Async.Sequence.Map<Async.Sequence.Failing<Self, E>, Output> {
        Async.Sequence.Map(base: failing(), transform: .asyncThrowing(transform))
    }

    @inlinable
    public func filter<E: Swift.Error>(
        _ isIncluded: @escaping (Element) throws(E) -> Bool
    ) -> Async.Sequence.Filter<Async.Sequence.Failing<Self, E>> {
        Async.Sequence.Filter(base: failing(), predicate: .syncThrowing(isIncluded))
    }

    @inlinable
    public func filter<E: Swift.Error>(
        _ isIncluded: @escaping (Element) async throws(E) -> Bool
    ) -> Async.Sequence.Filter<Async.Sequence.Failing<Self, E>> {
        Async.Sequence.Filter(base: failing(), predicate: .asyncThrowing(isIncluded))
    }

    @inlinable
    public func compactMap<Output, E: Swift.Error>(
        _ transform: @escaping (Element) throws(E) -> Output?
    ) -> Async.Sequence.Compact<Async.Sequence.Map<Async.Sequence.Failing<Self, E>, Output?>, Output> {
        Async.Sequence.Compact(base: Async.Sequence.Map(base: failing(), transform: .syncThrowing(transform)))
    }

    @inlinable
    public func compactMap<Output, E: Swift.Error>(
        _ transform: @escaping (Element) async throws(E) -> Output?
    ) -> Async.Sequence.Compact<Async.Sequence.Map<Async.Sequence.Failing<Self, E>, Output?>, Output> {
        Async.Sequence.Compact(base: Async.Sequence.Map(base: failing(), transform: .asyncThrowing(transform)))
    }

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
    ) -> Async.Sequence.Compact<Async.Sequence.Map<Self, Output?>, Output> {
        Async.Sequence.Compact(base: Async.Sequence.Map(base: self, transform: .sync(transform)))
    }

    @inlinable
    public func compactMap<Output>(
        _ transform: @escaping (Element) async -> Output?
    ) -> Async.Sequence.Compact<Async.Sequence.Map<Self, Output?>, Output> {
        Async.Sequence.Compact(base: Async.Sequence.Map(base: self, transform: .async(transform)))
    }

    @inlinable
    public func flatMap<Segment: AsyncSequence>(
        _ transform: @escaping (Element) -> Segment
    ) -> Async.Sequence.Join<Async.Sequence.Map<Self, Segment>>
    where Segment.Failure == Never {
        map(transform).joined()
    }

    @inlinable
    public func flatMap<Segment: AsyncSequence>(
        _ transform: @escaping (Element) -> Segment
    ) -> Async.Sequence.Join<Async.Sequence.Failing<Async.Sequence.Map<Self, Segment>, Segment.Failure>> {
        map(transform).joined()
    }

    @inlinable
    public func flatMap<Segment: AsyncSequence, E: Swift.Error>(
        _ transform: @escaping (Element) throws(E) -> Segment
    ) -> Async.Sequence.Join<Async.Sequence.Map<Async.Sequence.Map<Async.Sequence.Failing<Self, E>, Segment>, Async.Sequence.Failing<Segment, E>>>
    where Segment.Failure == Never {
        map(transform).joined()
    }

    @inlinable
    public func flatMap<Segment: AsyncSequence>(
        _ transform: @escaping (Element) async -> Segment
    ) -> Async.Sequence.Join<Async.Sequence.Map<Self, Segment>>
    where Segment.Failure == Never {
        map(transform).joined()
    }

    @inlinable
    public func flatMap<Segment: AsyncSequence>(
        _ transform: @escaping (Element) async -> Segment
    ) -> Async.Sequence.Join<Async.Sequence.Failing<Async.Sequence.Map<Self, Segment>, Segment.Failure>> {
        map(transform).joined()
    }

    @inlinable
    public func flatMap<Segment: AsyncSequence, E: Swift.Error>(
        _ transform: @escaping (Element) async throws(E) -> Segment
    ) -> Async.Sequence.Join<Async.Sequence.Map<Async.Sequence.Map<Async.Sequence.Failing<Self, E>, Segment>, Async.Sequence.Failing<Segment, E>>>
    where Segment.Failure == Never {
        map(transform).joined()
    }
}
