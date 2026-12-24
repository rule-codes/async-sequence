import Async_Sequence
import Async_Sequence_Operators
import Testing

@Suite
struct `Async.Sequence.Switch Tests` {
    @Test
    func `A new element cancels the sequence of the one before, and its cancellation is no error`() async throws {
        let segments = [Driven<Int>(.value(1)), Driven<Int>(.value(2), .value(3), .end)]
        let base = Driven<Int>(.value(0))
        var iterator = base.switching { segments[$0] }.makeAsyncIterator()
        #expect(try await iterator.next() == 1)
        base.control.give(.value(1))
        await segments[0].control.stopped()
        #expect(try await iterator.next() == 2)
        base.control.give(.end)
        #expect(try await iterator.next() == 3)
        #expect(try await iterator.next() == nil)
        #expect(base.control.running == 0 && segments[1].control.running == 0)
    }

    @Test
    func `An element of an older sequence that was not read is dropped`() async throws {
        let segments = [Driven<Int>(.value(1), .value(-1)), Driven<Int>(.value(2), .end)]
        let base = Driven<Int>(.value(0))
        var iterator = base.switching { segments[$0] }.makeAsyncIterator()
        #expect(try await iterator.next() == 1)
        base.control.give(.value(1))
        await segments[1].control.pulled(1)
        base.control.give(.end)
        #expect(try await iterator.next() == 2)
        #expect(try await iterator.next() == nil)
    }

    @Test
    func `A sequence of sequences is switched too, and may be empty`() async {
        let newest = Driven<Int>(.value(1), .value(2), .end)
        let outcome = await Outcome(Driven<Driven<Int>>(.value(newest), .end).switched())
        #expect(outcome.values == [1, 2] && outcome.failures.isEmpty && outcome.late == 0)
        let empty = await Outcome(Driven<Driven<Int>>(.end).switched())
        #expect(empty.values.isEmpty && empty.failures.isEmpty && empty.late == 0)
    }

    @Test
    func `Many switches in a row leave none of the sequences running, and none of their cancellations comes out`() async {
        for _ in 0..<50 {
            let segments = (0..<200).map { _ in Driven<Int>(.value(1)) }
            let last = Driven<Int>(.value(7), .end)
            let outcome = await Outcome<Int, Fault>(
                Produce(segments + [last]).source().switched()
            )
            #expect(outcome.values.last == 7 && outcome.failures.isEmpty && outcome.late == 0)
            #expect(segments.allSatisfy { $0.control.running == 0 } && last.control.running == 0)
        }
    }
}
