public import Async_Sequence
public import Either
public import _Concurrency

extension AsyncSequence where Element: AsyncSequence {

    @inlinable
    public func joined() -> Async.Sequence.Join<Self>
    where Element.Failure == Failure {
        Async.Sequence.Join(base: self)
    }

    @inlinable
    public func joined() -> Async.Sequence.Join<Async.Sequence.Map<Self, Async.Sequence.Failing<Element, Failure>>>
    where Element.Failure == Never {
        Async.Sequence.Join(base: Async.Sequence.Map(base: self, transform: { $0.failing() }))
    }

    @inlinable
    public func joined() -> Async.Sequence.Join<Async.Sequence.Map<Async.Sequence.Failing<Self, Either<Failure, Element.Failure>>, Async.Sequence.Failing<Element, Either<Failure, Element.Failure>>>> {
        Async.Sequence.Join(base: Async.Sequence.Map(base: failure(map: Either.left), transform: { $0.failure(map: Either.right) }))
    }
}
