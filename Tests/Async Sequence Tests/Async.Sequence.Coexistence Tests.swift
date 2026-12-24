internal import Async_Sequence
import Testing

private struct Mine<Value> {}

extension AsyncSequence {
    fileprivate func compacted<Wrapped>() -> Mine<Wrapped> where Element == Wrapped? { Mine() }
    fileprivate func interspersed(with separator: Element) -> Mine<Element> { Mine() }
    fileprivate func pairs() -> Mine<(Element, Element)> { Mine() }
    fileprivate func chunked(count: Int) -> Mine<[Element]> { Mine() }
}

extension Sequence {
    fileprivate var async: Mine<Element> { Mine() }
}

extension Set {
    fileprivate init<Source: AsyncSequence>(_ source: Source) async throws where Source.Element == Element {
        self.init()
        for try await element in source { insert(element) }
    }
}

@Suite
struct `Async.Sequence.Coexistence Tests` {
    @Test(.timeLimit(.minutes(1)))
    func `a user's own helpers are not ambiguous`() async throws {
        let optionals = AsyncStream<Int?> { $0.finish() }
        let plain = AsyncStream<Int> { $0.finish() }
        let compacted = optionals.compacted()
        let interspersed = plain.interspersed(with: 0)
        let pairs = plain.pairs()
        let chunked = plain.chunked(count: 2)
        let elements = [1].async
        _ = (compacted, interspersed, pairs, chunked, elements)
        let set = try await Set(plain)
        #expect(set.isEmpty)
    }

    @Test
    func `map stays the standard library's`() {
        let plain = AsyncStream<Int> { $0.finish() }
        let mapped = plain.map { $0 + 1 }
        #expect(type(of: mapped) == AsyncMapSequence<AsyncStream<Int>, Int>.self)
    }
}
