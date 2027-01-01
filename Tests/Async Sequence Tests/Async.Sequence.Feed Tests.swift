import Async_Broadcast
import Async_Sequence
import Async_Sequence_Operators
import Standard_Library_Extensions_Test_Support
import Testing

@Suite(.hang)
struct `Async.Sequence.Feed Tests` {
    @Test(arguments: Junction.allCases, [true, false])
    func `A source that fails while all wait cancels the other and its error comes once`(junction: Junction, isFirst: Bool) async {
        let (first, second) = (Driven<Int>(), Driven<Int>())
        if junction != .zip { second.control.give(.value(0)) }
        let reading = Task { await Outcome(junction(first, second)) }
        await first.control.pulled(1)
        await second.control.pulled(junction == .zip ? 1 : 2)
        (isFirst ? first : second).control.give(.failure("source"))
        let outcome = await reading.value
        #expect(outcome.failures == [.failed("source")] && outcome.late == 0)
        await first.control.stopped()
        await second.control.stopped()
    }

    @Test(arguments: Junction.allCases, [true, false])
    func `A source that fails before its first element gives only its error`(junction: Junction, isFirst: Bool) async {
        let (first, second) = isFirst ? (Driven<Int>(.failure("source")), Driven<Int>(.value(0))) : (Driven<Int>(), Driven<Int>(.failure("source")))
        let outcome = await Outcome(junction(first, second))
        #expect(outcome.values == (junction == .merge ? outcome.values : []))
        #expect(outcome.failures == [.failed("source")] && outcome.late == 0)
        await first.control.idle()
        await second.control.idle()
    }

    @Test(arguments: Junction.allCases, [true, false])
    func `A source that fails between two reads gives its error after the elements before it`(junction: Junction, isFirst: Bool) async throws {
        let (first, second) = (Driven<Int>(), Driven<Int>())
        var iterator = junction(first, second).makeAsyncIterator()
        junction.ready(first, second)
        if junction == .merge {
            #expect(try await Set([iterator.next(), iterator.next()]) == [[1], [2]])
        } else {
            #expect(try await iterator.next() != nil)
        }
        (isFirst ? first : second).control.give(.failure("source"))
        var failures: [Fault] = []
        var ended = false
        while !ended {
            do throws(Fault) { ended = try await iterator.next() == nil } catch { failures.append(error) }
        }
        #expect(failures == [.failed("source")])
        await first.control.stopped()
        await second.control.stopped()
    }

    @Test(arguments: Junction.allCases)
    func `A reader cancelled before the first element gets nothing`(junction: Junction) async {
        let (first, second) = (Driven<Int>(.value(1)), Driven<Int>(.value(2)))
        let reading = Task { await Outcome(junction(first, second), cancellingAfter: 0) }
        let outcome = await reading.value
        #expect(outcome.values.isEmpty && outcome.failures.isEmpty && outcome.late == 0)
        await first.control.idle()
        await second.control.idle()
    }

    @Test(arguments: Junction.allCases)
    func `A reader cancelled between elements gets no further element`(junction: Junction) async {
        let (first, second) = (Driven<Int>(), Driven<Int>())
        junction.ready(first, second)
        let reading = Task { await Outcome(junction(first, second), cancellingAfter: 1) }
        let outcome = await reading.value
        #expect(outcome.values.count == 1 && outcome.failures.isEmpty && outcome.late == 0)
        await first.control.stopped()
        await second.control.stopped()
    }

    @Test(arguments: Junction.allCases)
    func `A reader cancelled while all wait stops them all`(junction: Junction) async {
        let (first, second) = (Driven<Int>(), Driven<Int>())
        if junction == .switch { second.control.give(.value(0)) }
        let reading = Task { await Outcome(junction(first, second)) }
        await first.control.pulled(1)
        await second.control.pulled(1)
        reading.cancel()
        let outcome = await reading.value
        #expect(outcome.values.isEmpty && outcome.failures.isEmpty && outcome.late == 0)
        await first.control.stopped()
        await second.control.stopped()
    }

    @Test(arguments: Junction.allCases)
    func `A reader that leaves stops them all`(junction: Junction) async throws {
        let (first, second) = (Driven<Int>(), Driven<Int>())
        junction.ready(first, second)
        for try await _ in junction(first, second) { break }
        await first.control.stopped()
        await second.control.stopped()
    }

    @Test(arguments: Junction.allCases)
    func `Nothing runs before the first read`(junction: Junction) async {
        let (first, second) = (Driven<Int>(), Driven<Int>())
        let iterator = junction(first, second).makeAsyncIterator()
        await first.control.idle()
        await second.control.idle()
        withExtendedLifetime(iterator) {}
    }

    @Test(arguments: Junction.allCases)
    func `The error that came first is the only one, whatever the others answer to their cancellation`(junction: Junction) async {
        for _ in 0..<200 {
            let (first, second) = (Driven<Int>(), Driven<Int>())
            if junction != .zip { second.control.give(.value(0)) }
            second.control.give(.failure("second"))
            let outcome = await Outcome(junction(first, second))
            #expect(outcome.failures == [.failed("second")])
        }
    }

    @Test(arguments: Junction.allCases, [(true, true), (true, false), (false, true)])
    func `A cancelled reader returns at once, whichever source ignores its cancellation`(junction: Junction, isDeaf: (Bool, Bool)) async {
        let (first, second) = (Driven<Int>(isDeaf: isDeaf.0), Driven<Int>(isDeaf: isDeaf.1))
        if junction != .zip { second.control.give(.value(0)) }
        let reading = Task { await Outcome(junction(first, second)) }
        await first.control.pulled(1)
        await second.control.pulled(junction == .zip ? 1 : 2)
        reading.cancel()
        let outcome = await reading.value(while: [first, second].map(\.control).filter(\.isDeaf))
        #expect(outcome.values == (junction == .merge ? outcome.values : []) && outcome.failures.isEmpty && outcome.late == 0)
        await first.control.stopped()
        await second.control.stopped()
    }

    @Test(arguments: Junction.allCases, [true, false])
    func `The error of a source comes out at once beside one that ignores its cancellation`(junction: Junction, isFirst: Bool) async {
        let (first, second) = (Driven<Int>(isDeaf: !isFirst), Driven<Int>(isDeaf: isFirst))
        if junction != .zip { second.control.give(.value(0)) }
        let reading = Task { await Outcome(junction(first, second)) }
        await first.control.pulled(1)
        await second.control.pulled(junction == .zip ? 1 : 2)
        (isFirst ? first : second).control.give(.failure("source"))
        let outcome = await reading.value(while: [(isFirst ? second : first).control])
        #expect(outcome.failures == [.failed("source")] && outcome.late == 0)
        await first.control.stopped()
        await second.control.stopped()
    }

    @Test(arguments: [Junction.zip, .combine, .latest, .sample])
    func `A source that ends the whole ends it at once beside one that ignores its cancellation`(junction: Junction) async {
        let (first, second) = (Driven<Int>(), Driven<Int>(isDeaf: true))
        let reading = Task { await Outcome(junction(first, second)) }
        await second.control.pulled(1)
        first.control.give(.end)
        let outcome = await reading.value(while: [second.control])
        #expect(outcome.values.isEmpty && outcome.failures.isEmpty && outcome.late == 0)
        await first.control.stopped()
    }

    @Test(arguments: Junction.allCases)
    func `A source that answers its cancellation is released while another still ignores it`(junction: Junction) async {
        let (first, second) = (Driven<Int>(isDeaf: true), Driven<Int>())
        if junction != .zip { second.control.give(.value(0)) }
        let reading = Task { await Outcome(junction(first, second)) }
        await first.control.pulled(1)
        await second.control.pulled(junction == .zip ? 1 : 2)
        reading.cancel()
        await second.control.stopped()
        #expect(first.control.running == 1)
        first.control.give(.end)
        await first.control.stopped()
        _ = await reading.value
    }

    @Test
    func `An error is never lost to a source that ends at the same moment`() async {
        for _ in 0..<2_000 {
            let (first, second) = (Driven<Int>(), Driven<Int>())
            let reading = Task { await Outcome(first.merged(with: second)) }
            await first.control.pulled(1)
            await second.control.pulled(1)
            async let failing: Void = { first.control.give(.failure("source")) }()
            async let ending: Void = { second.control.give(.end) }()
            _ = await (failing, ending)
            let outcome = await reading.value
            #expect(outcome.failures == [.failed("source")])
        }
    }

    @Test(arguments: [true, false])
    func `A buffer and a shared sequence return at once too`(isShared: Bool) async {
        let source = Driven<Int>(isDeaf: true)
        let reading = Task {
            isShared ? await Outcome(source.shared(bound: .unbounded)) : await Outcome(source.buffered(.waiting(1)))
        }
        await source.control.pulled(1)
        reading.cancel()
        let outcome = await reading.value(while: [source.control])
        #expect(outcome.values.isEmpty && outcome.failures.isEmpty && outcome.late == 0)
    }
}
