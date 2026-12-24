import Async_Sequence
import Async_Sequence_Operators
struct Produce<Element: Sendable>: AsyncSequence, Sendable {
    let values: [Element]

    init(_ values: [Element]) {
        self.values = values
    }

    struct Iterator: AsyncIteratorProtocol {
        var index: Int = 0
        let values: [Element]
    }
}

extension Produce.Iterator {
    mutating func next(
        isolation actor: isolated (any Actor)? = #isolation
    ) async -> Element? {
        guard index < values.count else { return nil }
        defer { index += 1 }
        return values[index]
    }
}

extension Produce {
    func makeAsyncIterator() -> Iterator {
        Iterator(values: values)
    }
}
