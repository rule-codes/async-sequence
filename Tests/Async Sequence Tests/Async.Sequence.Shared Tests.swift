import Async_Broadcast
import Async_Sequence
import Async_Sequence_Operators
import Cardinal
import Ownership
import Synchronization
import Testing

@Suite
struct `Async.Sequence.Shared Tests` {
    private static func next(_ iterator: inout Async.Sequence.Shared<Feed>.AsyncIterator) async -> Int? {
        do throws(Feed.Fault) {
            return try await iterator.next()
        } catch {
            Issue.record(error)
            return nil
        }
    }

    @Test
    func `The first reader starts the source, once, and every reader gets every element`() async {
        let feed = Feed()
        let shared = feed.shared(bound: .unbounded)
        #expect(feed[\.starts] == 0)
        let readers = (0..<8).map { _ in Ownership.Slot(shared.makeAsyncIterator()) }
        for value in 1...100 { feed.add(.value(value)) }
        feed.add(.end)
        await withTaskGroup { group in
            for reader in readers { group.addTask { await Outcome(reading: reader.take(__unchecked: ())).values } }
            for await values in group { #expect(values == Array(1...100)) }
        }
        #expect(feed[\.starts] == 1)
    }

    @Test
    func `Readers that come at the same moment start the source once`() async {
        let feed = Feed([1, 2, 3])
        let shared = feed.shared(replay: 3, bound: .unbounded)
        await withTaskGroup { group in
            for _ in 0..<16 { group.addTask { Ownership.Slot(shared.makeAsyncIterator()) } }
            var readers: [Ownership.Slot<Async.Sequence.Shared<Feed>.AsyncIterator>] = []
            for await reader in group { readers.append(reader) }
            for reader in readers {
                var iterator = reader.take(__unchecked: ())
                #expect(await Self.next(&iterator) == 1)
                reader.store(__unchecked: iterator)
            }
        }
        #expect(feed[\.starts] == 1)
    }

    @Test
    func `A source started by call waits for it with its readers there, and a second call does nothing`() async {
        let feed = Feed([1, 2], then: .end)
        let shared = feed.shared(start: .call, bound: .unbounded)
        let first = shared.makeAsyncIterator()
        let second = shared.makeAsyncIterator()
        #expect(feed[\.starts] == 0)
        shared.start()
        shared.start()
        #expect(await Outcome(reading: first).values == [1, 2])
        #expect(await Outcome(reading: second).values == [1, 2])
        shared.start()
        #expect(feed[\.starts] == 1)
    }

    @Test
    func `A source started without a reader runs, and is cancelled with the sequence`() async {
        let feed = Feed([1, 2, 3])
        do {
            let shared = feed.shared(replay: 1, bound: .unbounded)
            shared.start()
            await feed.reach { $0.asked == 4 }
            var iterator = shared.makeAsyncIterator()
            #expect(await Self.next(&iterator) == 3)
            #expect(feed[\.starts] == 1 && feed[\.cancelled] == 0)
        }
        await feed.reach { $0.left == 1 }
        let unread = Feed([1])
        do {
            let shared = unread.shared(bound: .unbounded)
            shared.start()
            await unread.reach { $0.given == 1 }
            withExtendedLifetime(shared) {}
        }
        await unread.reach { $0.left == 1 }
    }

    @Test(arguments: [(0, []), (2, [4, 5]), (9, [1, 2, 3, 4, 5])] as [(Cardinal, [Int])])
    func `A reader that comes later gets as many elements again as asked, then the new ones`(replay: Cardinal, again: [Int]) async {
        let feed = Feed(Array(1...5))
        let shared = feed.shared(replay: replay, bound: .unbounded)
        var early = shared.makeAsyncIterator()
        for value in 1...5 { #expect(await Self.next(&early) == value) }
        let during = shared.makeAsyncIterator()
        feed.add(.value(6))
        feed.add(.end)
        #expect(await Outcome(reading: during).values == again + [6])
        #expect(await Self.next(&early) == 6)
        #expect(await Self.next(&early) == nil)
        let after = await Outcome(shared)
        #expect(after.values == Array((again + [6]).suffix(Int(clamping: replay))) && after.failures.isEmpty)
        #expect(feed[\.starts] == 1)
    }

    @Test
    func `A reader that falls behind its bound gets the newest and the loss is reported, beside one that keeps up`() async {
        let feed = Feed()
        let lost = Atomic(0)
        let shared = feed.shared(bound: .newest(2)) { loss in
            lost.add(Int(clamping: loss.droppedCount), ordering: .relaxed)
        }
        var fast = shared.makeAsyncIterator()
        let slow = shared.makeAsyncIterator()
        for value in 1...6 {
            feed.add(.value(value))
            #expect(await Self.next(&fast) == value)
        }
        feed.add(.end)
        #expect(await Self.next(&fast) == nil)
        #expect(await Outcome(reading: slow).values == [5, 6])
        #expect(lost.load(ordering: .relaxed) == 4)
    }

    @Test
    func `A reader without a bound falls behind and loses nothing`() async {
        let feed = Feed()
        let shared = feed.shared(bound: .unbounded)
        var fast = shared.makeAsyncIterator()
        let slow = shared.makeAsyncIterator()
        for value in 1...100 {
            feed.add(.value(value))
            #expect(await Self.next(&fast) == value)
        }
        feed.add(.end)
        #expect(await Outcome(reading: slow).values == Array(1...100))
    }

    @Test
    func `Every reader gets the failure once, after the elements it still had`() async {
        let feed = Feed()
        let shared = feed.shared(replay: 2, bound: .unbounded)
        let before = shared.makeAsyncIterator()
        let beside = shared.makeAsyncIterator()
        for step in [Feed.Step.value(1), .value(2), .value(3), .failure] { feed.add(step) }
        await feed.reach { $0.ended == 1 }
        for reader in [before, beside] {
            let outcome = await Outcome(reading: reader)
            #expect(outcome.values == [1, 2, 3] && outcome.failures == [.upstream] && outcome.late == 0)
        }
        let after = await Outcome(shared)
        #expect(after.values == [2, 3] && after.failures == [.upstream] && after.late == 0)
        #expect(feed[\.starts] == 1)
    }

    @Test
    func `One cancelled reader ends and the others go on`() async {
        let feed = Feed([1])
        let shared = feed.shared(bound: .unbounded)
        var staying = shared.makeAsyncIterator()
        let leaving = Ownership.Slot(shared.makeAsyncIterator())
        let reader = Task { await Outcome(reading: leaving.take(__unchecked: ())) }
        #expect(await Self.next(&staying) == 1)
        reader.cancel()
        let outcome = await reader.value
        #expect(outcome.failures.isEmpty && outcome.late == 0)
        feed.add(.value(2))
        #expect(await Self.next(&staying) == 2)
        #expect(feed[\.cancelled] == 0 && feed[\.starts] == 1)
    }

    @Test
    func `The last reader that leaves cancels the source, and the next reader starts it anew without a replay`() async {
        let feed = Feed([1, 2])
        let shared = feed.shared(replay: 2, bound: .unbounded)
        do {
            var first: Async.Sequence.Shared<Feed>.AsyncIterator? = shared.makeAsyncIterator()
            var second = shared.makeAsyncIterator()
            #expect(await Self.next(&second) == 1)
            #expect(await Self.next(&second) == 2)
            withExtendedLifetime(first) {}
            first = nil
            feed.add(.value(3))
            #expect(await Self.next(&second) == 3)
            #expect(feed[\.cancelled] == 0)
            withExtendedLifetime(second) {}
        }
        await feed.reach { $0.left == 1 }
        #expect(feed[\.starts] == 1)
        feed.add(.end)
        let anew = await Outcome(shared)
        #expect(anew.values == [1, 2, 3] && anew.failures.isEmpty && feed[\.starts] == 2)
    }

    @Test
    func `A cancelled reader gets nothing, also when an element waits for it`() async {
        let feed = Feed([1])
        let shared = feed.shared(replay: 1, bound: .unbounded)
        let staying = shared.makeAsyncIterator()
        await feed.reach { $0.asked == 2 }
        let leaving = Ownership.Slot(shared.makeAsyncIterator())
        let reader = Task { await Outcome(reading: leaving.take(__unchecked: ()), cancellingAfter: 0) }
        #expect(await reader.value.values.isEmpty)
        withExtendedLifetime(staying) {}
    }

    @Test
    func `A source that ignores its cancellation is not read on once the last reader left`() async {
        let base = Driven<Int>(isDeaf: true)
        do {
            let reader = base.shared(bound: .unbounded).makeAsyncIterator()
            await base.control.pulled(1)
            withExtendedLifetime(reader) {}
        }
        base.control.give(.value(1))
        await base.control.stopped()
        #expect(base.control.pulls == 1)
    }
}
