import Async_Sequence
import Async_Sequence_Operators
import Testing

@Suite
struct `Async.Sequence.Combine Tests` {
    @Test
    func `Every change after the first of each comes out, also after one source has ended`() async throws {
        let (first, second) = (Driven<Int>(.value(1), .value(2)), Driven<String>())
        let reading = Task { await Outcome(first.combined(with: second)) }
        await first.control.pulled(3)
        second.control.give(.value("a"))
        await second.control.pulled(2)
        second.control.give(.value("b"))
        await second.control.pulled(3)
        second.control.give(.end)
        await second.control.stopped()
        first.control.give(.value(3))
        first.control.give(.end)
        let outcome = await reading.value
        #expect(outcome.values.elementsEqual([(2, "a"), (2, "b"), (3, "b")], by: ==))
        #expect(outcome.failures.isEmpty && outcome.late == 0)
        await first.control.idle()
    }

    @Test
    func `Elements that come to every source at once give one change each`() async {
        for _ in 0..<100 {
            let (first, second, third) = (Driven<Int>(.value(1)), Driven<Int>(.value(2)), Driven<Int>(.value(3)))
            let reading = Task { await Outcome(first.combined(with: second, third)) }
            await first.control.pulled(2)
            await second.control.pulled(2)
            await third.control.pulled(2)
            first.control.give(.value(10))
            second.control.give(.value(20))
            third.control.give(.value(30))
            for source in [first, second, third] { source.control.give(.end) }
            let outcome = await reading.value
            #expect(outcome.values.count == 4 && outcome.values.first.map { $0 == (1, 2, 3) } == true)
            #expect(outcome.values.last.map { $0 == (10, 20, 30) } == true && outcome.failures.isEmpty)
        }
    }

    @Test
    func `Sources that race give no change twice, none out of order, and always the last`() async {
        for _ in 0..<500 {
            let outcome = await Outcome<(Int, Int, Int), Never>(
                Produce(Array(0..<8)).combined(with: Produce(Array(0..<8)), Produce(Array(0..<8)))
            )
            #expect(outcome.values.last.map { $0 == (7, 7, 7) } == true)
            for (last, next) in zip(outcome.values, outcome.values.dropFirst()) {
                #expect(next.0 >= last.0 && next.1 >= last.1 && next.2 >= last.2 && next != last)
            }
        }
    }

    @Test
    func `A source that ends without an element ends the whole`() async {
        let (first, second) = (Driven<Int>(.value(1)), Driven<Int>(.end))
        let outcome = await Outcome(first.combined(with: second))
        #expect(outcome.values.isEmpty && outcome.failures.isEmpty && outcome.late == 0)
        await first.control.idle()
        await second.control.idle()
    }

    @Test(arguments: [0, 1, 2])
    func `A failure of any of three sources ends the whole with it`(place: Int) async {
        let sources = (0..<3).map { Driven<Int>($0 == place ? .failure("source \($0)") : .value($0)) }
        let outcome = await Outcome(sources[0].combined(with: sources[1], sources[2]))
        #expect(outcome.values.isEmpty && outcome.failures == [.failed("source \(place)")] && outcome.late == 0)
    }

    @Test
    func `Four sources through the initializer`() async {
        let one = { (value: Int) in Driven<Int>(.value(value), .end).source { $0 } }
        let outcome = await Outcome(Async.Sequence.Combine(one(1), one(2), one(3), one(4)))
        #expect(outcome.values.count == 1 && outcome.values.first.map { $0 == (1, 2, 3, 4) } == true)
    }
}
