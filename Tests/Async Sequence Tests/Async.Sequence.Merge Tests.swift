import Async_Sequence
import Async_Sequence_Operators
import Either
import Testing

@Suite
struct `Async.Sequence.Merge Tests` {
    @Test
    func `Elements come in the order in which the sources give them, until the longest has ended`() async throws {
        let (first, second) = (Driven<Int>(), Driven<Int>())
        var iterator = first.merged(with: second).makeAsyncIterator()
        first.control.give(.value(1))
        #expect(try await iterator.next() == 1)
        second.control.give(.value(2))
        #expect(try await iterator.next() == 2)
        second.control.give(.end)
        first.control.give(.value(3))
        #expect(try await iterator.next() == 3)
        first.control.give(.value(4))
        #expect(try await iterator.next() == 4)
        first.control.give(.end)
        #expect(try await iterator.next() == nil)
        #expect(first.control.running == 0 && second.control.running == 0)
    }

    @Test
    func `Elements that come at once all come out, over any number of sources`() async {
        let sources = (Driven(.value(1), .end), Driven(.value(2), .value(3), .end), Driven<Int>(.end), Driven(.value(4), .end))
        let outcome = await Outcome(sources.0.merged(with: sources.1).merged(with: sources.2).merged(with: sources.3))
        #expect(outcome.values.sorted() == [1, 2, 3, 4] && outcome.failures.isEmpty && outcome.late == 0)
    }

    @Test
    func `Three sources are joined as one, until the last has ended`() async throws {
        let (first, second, third) = (Driven<Int>(), Driven<Int>(), Driven<Int>())
        var iterator = first.merged(with: second, third).makeAsyncIterator()
        third.control.give(.value(3))
        #expect(try await iterator.next() == 3)
        third.control.give(.end)
        second.control.give(.value(2))
        #expect(try await iterator.next() == 2)
        second.control.give(.end)
        first.control.give(.value(1))
        #expect(try await iterator.next() == 1)
        first.control.give(.end)
        #expect(try await iterator.next() == nil)
        #expect(first.control.running == 0 && second.control.running == 0 && third.control.running == 0)
    }

    @Test
    func `Each source keeps its order and none is lost`() async {
        let outcome = await Outcome<Int, Never>(Produce(Array(0..<500)).merged(with: Produce(Array(500..<1000))))
        #expect(outcome.values.filter { $0 < 500 } == Array(0..<500))
        #expect(outcome.values.filter { $0 >= 500 } == Array(500..<1000))
    }

    @Test
    func `A source is asked for no more than one element ahead`() async throws {
        let (first, second) = (Driven<Int>(.value(1), .value(2), .value(3)), Driven<Int>())
        var iterator = first.merged(with: second).makeAsyncIterator()
        #expect(try await iterator.next() == 1)
        await second.control.pulled(1)
        #expect(first.control.pulls == 1)
        #expect(try await iterator.next() == 2)
        #expect(first.control.pulls == 2)
    }

    @Test
    func `Sources with other failure types are joined under one`() async {
        let never = await Outcome<Int, Fault>(Driven(.value(1), .failure("source")).merged(with: Produce([]).source()))
        #expect(never.values == [1] && never.failures == [.failed("source")])
        let either = await Outcome<Int, Either<Fault, Never>>(
            Driven(.failure("source")).source(failure: Either.left).merged(with: Produce([Int]()).source())
        )
        #expect(either.failures == [.left(.failed("source"))])
    }
}
