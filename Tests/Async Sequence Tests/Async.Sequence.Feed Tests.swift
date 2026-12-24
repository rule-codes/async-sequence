import Async_Sequence
import Async_Sequence_Operators
import Testing

@Suite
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
        #expect(first.control.running == 0 && second.control.running == 0)
    }

    @Test(arguments: Junction.allCases, [true, false])
    func `A source that fails before its first element gives only its error`(junction: Junction, isFirst: Bool) async {
        let (first, second) = isFirst ? (Driven<Int>(.failure("source")), Driven<Int>(.value(0))) : (Driven<Int>(), Driven<Int>(.failure("source")))
        let outcome = await Outcome(junction(first, second))
        #expect(outcome.values == (junction == .merge ? outcome.values : []))
        #expect(outcome.failures == [.failed("source")] && outcome.late == 0)
        #expect(first.control.running == 0 && second.control.running == 0)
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
        #expect(first.control.running == 0 && second.control.running == 0)
    }

    @Test(arguments: Junction.allCases)
    func `A reader cancelled before the first element gets the sources' answer to it`(junction: Junction) async {
        let (first, second) = (Driven<Int>(.value(1)), Driven<Int>(.value(2)))
        let reading = Task { await Outcome(junction(first, second), cancellingAfter: 0) }
        let outcome = await reading.value
        #expect(outcome.values.isEmpty && outcome.failures == [.cancelled] && outcome.late == 0)
        #expect(first.control.running == 0 && second.control.running == 0)
    }

    @Test(arguments: Junction.allCases)
    func `A reader cancelled between elements gets no further element`(junction: Junction) async {
        let (first, second) = (Driven<Int>(), Driven<Int>())
        junction.ready(first, second)
        let reading = Task { await Outcome(junction(first, second), cancellingAfter: 1) }
        let outcome = await reading.value
        #expect(outcome.values.count == 1 && outcome.failures == [.cancelled] && outcome.late == 0)
        #expect(first.control.running == 0 && second.control.running == 0)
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
        #expect(outcome.values.isEmpty && outcome.failures == [.cancelled] && outcome.late == 0)
        #expect(first.control.running == 0 && second.control.running == 0)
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
        #expect(first.control.running == 0 && second.control.running == 0)
        withExtendedLifetime(iterator) {}
    }

    @Test(arguments: Junction.allCases)
    func `The error that came first wins over the answers to its cancellation`(junction: Junction) async {
        for _ in 0..<200 {
            let (first, second) = (Driven<Int>(), Driven<Int>())
            if junction != .zip { second.control.give(.value(0)) }
            second.control.give(.failure("second"))
            let outcome = await Outcome(junction(first, second))
            #expect(outcome.failures == [.failed("second")])
        }
    }
}
