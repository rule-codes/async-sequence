public import _Concurrency

extension Async.Sequence {
    public struct Distinct<Base: AsyncSequence> {
        @usableFromInline
        let base: Base

        @inlinable
        public init(base: Base) {
            self.base = base
        }
    }
}

extension Async.Sequence.Distinct: Sendable where Base: Sendable {}

extension Async.Sequence.Distinct {
    @inlinable
    public func consecutive(
        by areEqual: @escaping (Base.Element, Base.Element) throws(Base.Failure) -> Bool
    ) -> Consecutive {
        Consecutive(base: base, areEqual: .sync(areEqual))
    }

    @inlinable
    public func consecutive(
        by areEqual: @escaping (Base.Element, Base.Element) async throws(Base.Failure) -> Bool
    ) -> Consecutive {
        Consecutive(base: base, areEqual: .async(areEqual))
    }
}

extension Async.Sequence.Distinct where Base.Element: Equatable {
    @inlinable
    public func consecutive() -> Consecutive {
        Consecutive(base: base, areEqual: .sync { $0 == $1 })
    }
}

extension Async.Sequence.Distinct: Swift.Equatable where Base: Swift.Equatable {}
extension Async.Sequence.Distinct: Swift.Hashable where Base: Swift.Hashable {}
