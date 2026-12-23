public import _Concurrency

extension Swift::RangeReplaceableCollection {
    @inlinable
    public init<Source: AsyncSequence>(
        _ source: Source
    ) async throws(Source.Failure) where Source.Element == Element {
        self.init()
        for try await element in source { append(element) }
    }
}
