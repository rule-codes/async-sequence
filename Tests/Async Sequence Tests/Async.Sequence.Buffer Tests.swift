import Async_Sequence
import Async_Sequence_Operators
import Testing

@Suite
struct `Async.Sequence.Buffer Tests` {
    static let bounds: [Async.Sequence.Bound] = [.waiting(3), .oldest(3), .newest(3), .unbounded]

    @Test
    func `Waiting holds its count and one more waits outside, and nothing is lost`() async throws(Feed.Fault) {
        let feed = Feed(Array(1...100), then: .end)
        var iterator = feed.buffered(.waiting(3)).makeAsyncIterator()
        await feed.reach { $0.given == 4 }
        for value in 1...90 {
            #expect(feed[\.given] <= value + 3)
            #expect(try await iterator.next() == value)
            await feed.reach { $0.given == value + 4 }
        }
        let outcome = await Outcome(reading: iterator)
        #expect(outcome.values == Array(91...100) && outcome.failures.isEmpty && outcome.late == 0)
    }

    @Test(arguments: [
        (Async.Sequence.Bound.oldest(3), [1, 2, 3]),
        (.newest(3), [8, 9, 10]),
        (.unbounded, Array(1...10)),
        (.oldest(0), [1]),
        (.newest(0), [10]),
    ])
    func `A reader slower than the source gets what the rule keeps`(bound: Async.Sequence.Bound, kept: [Int]) async {
        let feed = Feed(Array(1...10), then: .end)
        let iterator = feed.buffered(bound).makeAsyncIterator()
        await feed.reach { $0.ended == 1 }
        let outcome = await Outcome(reading: iterator)
        #expect(outcome.values == kept && outcome.failures.isEmpty && outcome.late == 0)
    }

    @Test(arguments: Self.bounds)
    func `A reader faster than the source gets every element`(bound: Async.Sequence.Bound) async throws(Feed.Fault) {
        let feed = Feed()
        var iterator = feed.buffered(bound).makeAsyncIterator()
        for value in 1...20 {
            feed.add(.value(value))
            #expect(try await iterator.next() == value)
        }
        feed.add(.end)
        #expect(try await iterator.next() == nil)
    }

    @Test(arguments: Self.bounds)
    func `The elements still held come before the failure, which comes once`(bound: Async.Sequence.Bound) async {
        let feed = Feed([1, 2], then: .failure)
        let iterator = feed.buffered(bound).makeAsyncIterator()
        await feed.reach { $0.ended == 1 }
        let outcome = await Outcome(reading: iterator)
        #expect(outcome.values == [1, 2] && outcome.failures == [.upstream] && outcome.late == 0)
    }

    @Test(arguments: Self.bounds)
    func `A cancelled reader ends and its source is cancelled`(bound: Async.Sequence.Bound) async {
        let feed = Feed([1])
        let reader = Task { await Outcome(feed.buffered(bound)) }
        await feed.reach { $0.given == 1 }
        reader.cancel()
        let outcome = await reader.value
        #expect(outcome.failures.isEmpty && outcome.late == 0)
        await feed.reach { $0.left == 1 }
    }

    @Test(arguments: Self.bounds)
    func `A reader that goes away cancels the source, also one that waits for room`(bound: Async.Sequence.Bound) async {
        let feed = Feed(Array(1...10))
        do {
            let iterator = feed.buffered(bound).makeAsyncIterator()
            await feed.reach { $0.given >= 4 }
            withExtendedLifetime(iterator) {}
        }
        await feed.reach { $0.left == 1 }
    }

    @Test
    func `A reader that goes away lets go of the elements it held, also when the source ignores its cancellation`() async {
        let held = Feed()
        let source = Driven<Feed.Visit>(.value(Feed.Visit(feed: held)), .value(Feed.Visit(feed: held)), isDeaf: true)
        do {
            let iterator = source.buffered(.unbounded).makeAsyncIterator()
            await source.control.pulled(3)
            #expect(held[\.left] == 0)
            withExtendedLifetime(iterator) {}
        }
        #expect(held[\.left] == 2 && source.control.running == 1)
        source.control.give(.end)
        await source.control.stopped()
    }

    @Test
    func `Each reader reads the source for itself`() async {
        let feed = Feed([1, 2, 3], then: .end)
        let buffer = feed.buffered(.waiting(1))
        #expect(feed[\.starts] == 0)
        #expect(await Outcome(buffer).values == [1, 2, 3])
        #expect(await Outcome(buffer).values == [1, 2, 3])
        #expect(feed[\.starts] == 2)
    }
}
