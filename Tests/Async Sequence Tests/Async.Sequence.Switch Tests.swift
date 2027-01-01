import Async_Sequence
import Async_Sequence_Operators
import Standard_Library_Extensions_Test_Support
import Testing

@Suite(.hang)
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
        await base.control.idle()
        await segments[1].control.idle()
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
    func `An element that waits for the reader is dropped once a newer sequence is there`() async throws {
        for _ in 0..<100 {
            let segments = (0..<3).map { Driven<Int>(.value($0)) }
            let base = Driven<Int>(.value(0))
            var iterator = base.switching { segments[$0] }.makeAsyncIterator()
            #expect(try await iterator.next() == 0)
            base.control.give(.value(1))
            await segments[1].control.pulled(1)
            await base.control.pulled(3)
            base.control.give(.value(2))
            await segments[1].control.stopped()
            #expect(try await iterator.next() == 2)
        }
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
    func `An older sequence that ignores its cancellation holds up neither the newest nor the end`() async {
        let segments = [Driven<Int>(isDeaf: true), Driven<Int>(.value(2), .end)]
        let base = Driven<Int>(.value(0))
        let reading = Task { await Outcome(base.switching { segments[$0] }) }
        await segments[0].control.pulled(1)
        base.control.give(.value(1))
        base.control.give(.end)
        let outcome = await reading.value(while: [segments[0].control])
        #expect(outcome.values == [2] && outcome.failures.isEmpty && outcome.late == 0)
        await base.control.stopped()
        await segments[1].control.stopped()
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
            for segment in segments + [last] { await segment.control.idle() }
        }
    }
}
