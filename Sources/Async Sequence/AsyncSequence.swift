public import Cardinal
public import Either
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
    where Segment.Failure == Failure {
        map(transform).joined()
    }

    @inlinable
    public func flatMap<Segment: AsyncSequence>(
        _ transform: @escaping (Element) -> Segment
    ) -> Async.Sequence.Join<Async.Sequence.Map<Async.Sequence.Map<Self, Segment>, Async.Sequence.Failing<Segment, Failure>>>
    where Segment.Failure == Never {
        map(transform).joined()
    }

    @inlinable
    public func flatMap<Segment: AsyncSequence>(
        _ transform: @escaping (Element) async -> Segment
    ) -> Async.Sequence.Join<Async.Sequence.Map<Self, Segment>>
    where Segment.Failure == Failure {
        map(transform).joined()
    }

    @inlinable
    public func flatMap<Segment: AsyncSequence>(
        _ transform: @escaping (Element) async -> Segment
    ) -> Async.Sequence.Join<Async.Sequence.Map<Async.Sequence.Map<Self, Segment>, Async.Sequence.Failing<Segment, Failure>>>
    where Segment.Failure == Never {
        map(transform).joined()
    }

    @inlinable
    public func concatenated<Other: AsyncSequence>(
        with other: Other
    )
        -> Async.Sequence.Concatenation<Self, Other>
    where Other.Element == Element, Other.Failure == Failure {
        Async.Sequence.Concatenation(first: self, second: other)
    }

    @inlinable
    public func interspersed(
        with separator: Element
    )
        -> Async.Sequence.Interspersion<Self, Async.Sequence.Once<Element, Failure>>
    {
        interspersed(with: Async.Sequence.Once(element: separator))
    }

    @inlinable
    public func interspersed<Separator: AsyncSequence>(
        with separator: Separator
    )
        -> Async.Sequence.Interspersion<Self, Separator>
    where Separator.Element == Element, Separator.Failure == Failure {
        Async.Sequence.Interspersion(base: self, separator: separator)
    }

    @inlinable
    public func pairs()
        -> Async.Sequence.Pairs<Self>
    {
        Async.Sequence.Pairs(base: self)
    }

    @inlinable
    public func compacted<Wrapped>()
        -> Async.Sequence.Compact<Self, Wrapped>
    where Element == Wrapped? {
        Async.Sequence.Compact(base: self)
    }

    @inlinable
    public func scan<Output>(
        _ initial: Output,
        _ accumulator: @escaping (Output, Element) throws(Failure) -> Output
    )
        -> Async.Sequence.Scan<Self, Output>
    {
        Async.Sequence.Scan(base: self, start: .value(initial), combine: .sync(accumulator))
    }

    @inlinable
    public func scan(
        _ accumulator: @escaping (Element, Element) throws(Failure) -> Element
    )
        -> Async.Sequence.Scan<Self, Element>
    {
        Async.Sequence.Scan(base: self, start: .element { $0 }, combine: .sync(accumulator))
    }

    @inlinable
    public func scan<Output>(
        _ initial: Output,
        _ accumulator: @escaping (Output, Element) async throws(Failure) -> Output
    )
        -> Async.Sequence.Scan<Self, Output>
    {
        Async.Sequence.Scan(base: self, start: .value(initial), combine: .async(accumulator))
    }

    @inlinable
    public func scan(
        _ accumulator: @escaping (Element, Element) async throws(Failure) -> Element
    )
        -> Async.Sequence.Scan<Self, Element>
    {
        Async.Sequence.Scan(base: self, start: .element { $0 }, combine: .async(accumulator))
    }

    @inlinable
    public func chunked(
        count: Cardinal
    )
        -> Async.Sequence.Chunk<Self>
    {
        Async.Sequence.Chunk(base: self, boundary: .count(Int(clamping: Swift::max(.one, count))))
    }

    @inlinable
    public func chunked(
        by belong: @escaping (Element, Element) throws(Failure) -> Bool
    )
        -> Async.Sequence.Chunk<Self>
    {
        Async.Sequence.Chunk(base: self, boundary: .neighbours(.sync(belong)))
    }

    @inlinable
    public func chunked(
        by belong: @escaping (Element, Element) async throws(Failure) -> Bool
    )
        -> Async.Sequence.Chunk<Self>
    {
        Async.Sequence.Chunk(base: self, boundary: .neighbours(.async(belong)))
    }

    @inlinable
    public func chunked<Key: Equatable>(
        on key: @escaping (Element) throws(Failure) -> Key
    )
        -> Async.Sequence.Map<Async.Sequence.Chunk<Async.Sequence.Map<Self, (Key, Element)>>, (Key, [Element])>
    {
        Async.Sequence.Map(
            base: Async.Sequence.Chunk(
                base: Async.Sequence.Map(
                    base: self,
                    transform: .syncThrowing { (element: Element) throws(Failure) -> (Key, Element) in (try key(element), element) }
                ),
                boundary: .neighbours(.sync { $0.0 == $1.0 })
            ),
            transform: .sync { chunk in (chunk[0].0, chunk.map { $0.1 }) }
        )
    }

    @inlinable
    public func chunked<Key: Equatable>(
        on key: @escaping (Element) async throws(Failure) -> Key
    )
        -> Async.Sequence.Map<Async.Sequence.Chunk<Async.Sequence.Map<Self, (Key, Element)>>, (Key, [Element])>
    {
        Async.Sequence.Map(
            base: Async.Sequence.Chunk(
                base: Async.Sequence.Map(
                    base: self,
                    transform: .asyncThrowing { (element: Element) async throws(Failure) -> (Key, Element) in (try await key(element), element) }
                ),
                boundary: .neighbours(.sync { $0.0 == $1.0 })
            ),
            transform: .sync { chunk in (chunk[0].0, chunk.map { $0.1 }) }
        )
    }

    @inlinable
    public func transduced<State, Output>(
        by transducer: Async.Sequence.Transducer<Element, State, Output>
    )
        -> Async.Sequence.Transduction<Self, State, Output>
    {
        Async.Sequence.Transduction(base: self, transducer: transducer)
    }

    @inlinable
    public var distinct: Async.Sequence.Distinct<Self> {
        Async.Sequence.Distinct(base: self)
    }
}

extension AsyncSequence {

    @inlinable
    public func map<Output, E: Swift.Error>(
        _ transform: @escaping (Element) throws(E) -> Output
    ) -> Async.Sequence.Map<Async.Sequence.Failing<Self, Either<Failure, E>>, Output> {
        Async.Sequence.Map(
            base: failure(map: Either.left),
            transform: .syncThrowing { (element: Element) throws(Either<Failure, E>) -> Output in
                do throws(E) { return try transform(element) } catch { throw .right(error) }
            }
        )
    }

    @inlinable
    public func map<Output, E: Swift.Error>(
        _ transform: @escaping (Element) async throws(E) -> Output
    ) -> Async.Sequence.Map<Async.Sequence.Failing<Self, Either<Failure, E>>, Output> {
        Async.Sequence.Map(
            base: failure(map: Either.left),
            transform: .asyncThrowing { (element: Element) async throws(Either<Failure, E>) -> Output in
                do throws(E) { return try await transform(element) } catch { throw .right(error) }
            }
        )
    }

    @inlinable
    public func filter<E: Swift.Error>(
        _ isIncluded: @escaping (Element) throws(E) -> Bool
    ) -> Async.Sequence.Filter<Async.Sequence.Failing<Self, Either<Failure, E>>> {
        Async.Sequence.Filter(
            base: failure(map: Either.left),
            predicate: .syncThrowing { (element: Element) throws(Either<Failure, E>) -> Bool in
                do throws(E) { return try isIncluded(element) } catch { throw .right(error) }
            }
        )
    }

    @inlinable
    public func filter<E: Swift.Error>(
        _ isIncluded: @escaping (Element) async throws(E) -> Bool
    ) -> Async.Sequence.Filter<Async.Sequence.Failing<Self, Either<Failure, E>>> {
        Async.Sequence.Filter(
            base: failure(map: Either.left),
            predicate: .asyncThrowing { (element: Element) async throws(Either<Failure, E>) -> Bool in
                do throws(E) { return try await isIncluded(element) } catch { throw .right(error) }
            }
        )
    }

    @inlinable
    public func compactMap<Output, E: Swift.Error>(
        _ transform: @escaping (Element) throws(E) -> Output?
    ) -> Async.Sequence.Compact<Async.Sequence.Map<Async.Sequence.Failing<Self, Either<Failure, E>>, Output?>, Output> {
        Async.Sequence.Compact(
            base: Async.Sequence.Map(
                base: failure(map: Either.left),
                transform: .syncThrowing { (element: Element) throws(Either<Failure, E>) -> Output? in
                    do throws(E) { return try transform(element) } catch { throw .right(error) }
                }
            )
        )
    }

    @inlinable
    public func compactMap<Output, E: Swift.Error>(
        _ transform: @escaping (Element) async throws(E) -> Output?
    ) -> Async.Sequence.Compact<Async.Sequence.Map<Async.Sequence.Failing<Self, Either<Failure, E>>, Output?>, Output> {
        Async.Sequence.Compact(
            base: Async.Sequence.Map(
                base: failure(map: Either.left),
                transform: .asyncThrowing { (element: Element) async throws(Either<Failure, E>) -> Output? in
                    do throws(E) { return try await transform(element) } catch { throw .right(error) }
                }
            )
        )
    }

    @inlinable
    public func flatMap<Segment: AsyncSequence>(
        _ transform: @escaping (Element) -> Segment
    )
        -> Async.Sequence.Join<
            Async.Sequence.Map<Async.Sequence.Failing<Async.Sequence.Map<Self, Segment>, Either<Failure, Segment.Failure>>, Async.Sequence.Failing<Segment, Either<Failure, Segment.Failure>>>
        >
    {
        map(transform).joined()
    }

    @inlinable
    public func flatMap<Segment: AsyncSequence, E: Swift.Error>(
        _ transform: @escaping (Element) throws(E) -> Segment
    )
        -> Async.Sequence.Join<
            Async.Sequence.Map<
                Async.Sequence.Failing<Async.Sequence.Map<Async.Sequence.Failing<Self, Either<Failure, E>>, Segment>, Either<Either<Failure, E>, Segment.Failure>>,
                Async.Sequence.Failing<Segment, Either<Either<Failure, E>, Segment.Failure>>
            >
        >
    {
        map(transform).joined()
    }

    @inlinable
    public func flatMap<Segment: AsyncSequence>(
        _ transform: @escaping (Element) async -> Segment
    )
        -> Async.Sequence.Join<
            Async.Sequence.Map<Async.Sequence.Failing<Async.Sequence.Map<Self, Segment>, Either<Failure, Segment.Failure>>, Async.Sequence.Failing<Segment, Either<Failure, Segment.Failure>>>
        >
    {
        map(transform).joined()
    }

    @inlinable
    public func flatMap<Segment: AsyncSequence, E: Swift.Error>(
        _ transform: @escaping (Element) async throws(E) -> Segment
    )
        -> Async.Sequence.Join<
            Async.Sequence.Map<
                Async.Sequence.Failing<Async.Sequence.Map<Async.Sequence.Failing<Self, Either<Failure, E>>, Segment>, Either<Either<Failure, E>, Segment.Failure>>,
                Async.Sequence.Failing<Segment, Either<Either<Failure, E>, Segment.Failure>>
            >
        >
    {
        map(transform).joined()
    }
}

extension AsyncSequence {

    @inlinable
    public func failure<E: Swift.Error>(
        map transform: @escaping (Failure) -> E
    ) -> Async.Sequence.Failing<Self, E> {
        Async.Sequence.Failing(base: self, transform: transform)
    }
}
