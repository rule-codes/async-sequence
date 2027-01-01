import Async_Sequence
import Async_Sequence_Operators
import Standard_Library_Extensions_Test_Support
import Testing

@Suite(.hang)
struct `Async.Sequence.Sample Tests` {
    @Test
    func `Each trigger gives the newest element, again when no other came, and nothing before the first`() async {
        let (base, trigger) = (Driven<Int>(), Driven<String>(.value("early")))
        let reading = Task { await Outcome(base.sampled(on: trigger)) }
        await trigger.control.pulled(2)
        for value in 1...3 { base.control.give(.value(value)) }
        await base.control.pulled(4)
        trigger.control.give(.value("first"))
        await trigger.control.pulled(3)
        trigger.control.give(.value("again"))
        await trigger.control.pulled(4)
        base.control.give(.value(4))
        base.control.give(.end)
        await base.control.stopped()
        trigger.control.give(.value("after the end"))
        trigger.control.give(.end)
        let outcome = await reading.value
        #expect(outcome.values == [3, 3, 4] && outcome.failures.isEmpty && outcome.late == 0)
        await trigger.control.idle()
    }

    @Test
    func `A source that ends without an element ends the samples and cancels the trigger`() async {
        let (base, trigger) = (Driven<Int>(.end), Driven<Int>(.value(1)))
        let outcome = await Outcome(base.sampled(on: trigger))
        #expect(outcome.values.isEmpty && outcome.failures.isEmpty && outcome.late == 0)
        await base.control.idle()
        await trigger.control.idle()
    }
}
