internal import Async_Sequence
import Standard_Library_Extensions_Test_Support
import Testing

#if Clock
    internal import Async_Sequence_Clock
    internal import Clock_Concurrency

    extension AsyncSequence {
        fileprivate func debounced<Timer: Clock.`Protocol`>(for pause: Timer.Duration, clock: Timer) -> Mine<Element> { Mine() }
        fileprivate func chunked<Timer: Clock.`Protocol`>(for stretch: Timer.Duration, clock: Timer) -> Mine<[Element]> { Mine() }
    }
#endif

private struct Mine<Value> {}

extension AsyncSequence {
    fileprivate func compacted<Wrapped>() -> Mine<Wrapped> where Element == Wrapped? { Mine() }
    fileprivate func interspersed(with separator: Element) -> Mine<Element> { Mine() }
    fileprivate func pairs() -> Mine<(Element, Element)> { Mine() }
    fileprivate func chunked(count: Int) -> Mine<[Element]> { Mine() }
}

extension Swift.Sequence {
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
    @Test(.hang)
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

    #if Clock
        @Test
        func `a user's own helpers over a clock are not ambiguous`() {
            let plain = AsyncStream<Int> { $0.finish() }
            let debounced = plain.debounced(for: .seconds(1), clock: Clock.Test())
            let chunked = plain.chunked(for: .seconds(1), clock: Clock.Test())
            #expect(type(of: debounced) == Mine<Int>.self)
            #expect(type(of: chunked) == Mine<[Int]>.self)
        }
    #endif

    @Test
    func `map stays the standard library's`() {
        let plain = AsyncStream<Int> { $0.finish() }
        let mapped = plain.map { $0 + 1 }
        #expect(type(of: mapped) == AsyncMapSequence<AsyncStream<Int>, Int>.self)
    }
}
