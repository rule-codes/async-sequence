public import Async_Sequence
public import _Concurrency

extension AsyncSequence where Element: AsyncSequence, Failure == Never {

    @inlinable
    public func joined() -> Async.Sequence.Join<Self>
    where Element.Failure == Never {
        Async.Sequence.Join(base: self)
    }

    @inlinable
    public func joined() -> Async.Sequence.Join<Async.Sequence.Failing<Self, Element.Failure>> {
        Async.Sequence.Join(base: failing())
    }
}
