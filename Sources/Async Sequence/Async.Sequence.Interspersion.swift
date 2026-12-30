public import _Concurrency

extension Async.Sequence {
    public struct Interspersion<Base: AsyncSequence, Separator: AsyncSequence>
    where Base.Element == Separator.Element, Base.Failure == Separator.Failure {
        @usableFromInline
        let base: Base

        @usableFromInline
        let separator: Separator

        @inlinable
        public init(base: Base, separator: Separator) {
            self.base = base
            self.separator = separator
        }
    }
}

extension Async.Sequence.Interspersion: Sendable
where Base: Sendable, Separator: Sendable {}

extension Async.Sequence.Interspersion: AsyncSequence {
    public typealias Element = Base.Element

    @inlinable
    public func makeAsyncIterator() -> Async.Sequence.Sealed<Iterator> {
        Async.Sequence.Sealed(Iterator(iterator: base.makeAsyncIterator(), separator: separator))
    }
}

extension Async.Sequence.Interspersion: Swift.Equatable where Base: Swift.Equatable, Separator: Swift.Equatable {}
extension Async.Sequence.Interspersion: Swift.Hashable where Base: Swift.Hashable, Separator: Swift.Hashable {}
