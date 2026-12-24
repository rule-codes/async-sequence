import Async_Sequence
import Async_Sequence_Operators
import Testing

@Suite
struct `Async.Sequence.Latest Tests` {
    @Test
    func `Only the first source's elements come out, each with the newest of the other`() async throws {
        let (base, other) = (Driven<Int>(.value(1)), Driven<String>())
        let reading = Task { await Outcome(base.latest(from: other)) }
        await base.control.pulled(2)
        for name in ["a", "b", "c"] { other.control.give(.value(name)) }
        await other.control.pulled(4)
        base.control.give(.value(2))
        await base.control.pulled(3)
        other.control.give(.value("d"))
        await other.control.pulled(5)
        other.control.give(.end)
        await other.control.stopped()
        base.control.give(.value(3))
        base.control.give(.value(4))
        base.control.give(.end)
        let outcome = await reading.value
        #expect(outcome.values.elementsEqual([(2, "c"), (3, "d"), (4, "d")], by: ==))
        #expect(outcome.failures.isEmpty && outcome.late == 0 && base.control.running == 0)
    }

    @Test
    func `The end of the first source cancels the other`() async {
        let (base, other) = (Driven<Int>(.end), Driven<Int>(.value(1)))
        let outcome = await Outcome(base.latest(from: other))
        #expect(outcome.values.isEmpty && outcome.failures.isEmpty && outcome.late == 0)
        #expect(base.control.running == 0 && other.control.running == 0)
    }

    @Test
    func `Another source that ends without an element ends the whole`() async {
        let (base, other) = (Driven<Int>(.value(1)), Driven<Int>(.end))
        let outcome = await Outcome(base.latest(from: other))
        #expect(outcome.values.isEmpty && outcome.failures.isEmpty && outcome.late == 0)
        #expect(base.control.running == 0 && other.control.running == 0)
    }
}
