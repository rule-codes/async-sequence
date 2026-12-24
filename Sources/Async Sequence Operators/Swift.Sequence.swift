public import Async_Sequence

extension Swift::Sequence {
    @inlinable
    public var async: Async.Sequence.Elements<Self> {
        Async.Sequence.Elements(base: self)
    }
}
