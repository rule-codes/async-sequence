public import _Concurrency

extension Swift::Dictionary {
    @_disfavoredOverload
    @inlinable
    public init<Source: AsyncSequence>(
        _ source: Source,
        uniquingKeysWith combine: (Value, Value) async throws(Source.Failure) -> Value
    ) async throws(Source.Failure) where Source.Element == (Key, Value) {
        self.init()
        for try await (key, value) in source {
            guard let present = self[key] else {
                self[key] = value
                continue
            }
            self[key] = try await combine(present, value)
        }
    }

    @inlinable
    public init<Source: AsyncSequence>(
        _ source: Source,
        uniquingKeysWith combine: (Value, Value) async -> Value
    ) async throws(Source.Failure) where Source.Element == (Key, Value) {
        try await self.init(source, uniquingKeysWith: { (first: Value, second: Value) async throws(Source.Failure) -> Value in await combine(first, second) })
    }

    @_disfavoredOverload
    @inlinable
    public init<Source: AsyncSequence>(
        grouping source: Source,
        by key: (Source.Element) async throws(Source.Failure) -> Key
    ) async throws(Source.Failure) where Value == [Source.Element] {
        self.init()
        for try await element in source {
            self[try await key(element), default: []].append(element)
        }
    }

    @inlinable
    public init<Source: AsyncSequence>(
        grouping source: Source,
        by key: (Source.Element) async -> Key
    ) async throws(Source.Failure) where Value == [Source.Element] {
        try await self.init(grouping: source, by: { (element: Source.Element) async throws(Source.Failure) -> Key in await key(element) })
    }
}
