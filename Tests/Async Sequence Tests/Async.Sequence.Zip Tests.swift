import Async_Sequence
import Async_Sequence_Operators
import Testing

@Suite
struct `Async.Sequence.Zip Tests` {
    @Test(arguments: [(0, 0), (0, 3), (3, 0), (3, 3), (5, 2), (2, 5)])
    func `Pairs agree with zip over arrays of any length`(lengths: (Int, Int)) async {
        let (numbers, words) = (Array(0..<lengths.0), (0..<lengths.1).map { "\($0)" })
        let outcome = await Outcome<(Int, String), Never>(Produce(numbers).zipped(with: Produce(words)))
        #expect(outcome.values.elementsEqual(zip(numbers, words), by: ==) && outcome.late == 0)
    }

    @Test
    func `A pair waits for its slowest source`() async throws {
        let (first, second) = (Driven<Int>(.value(1), .value(2)), Driven<String>())
        let reading = Task { await Outcome(first.zipped(with: second)) }
        await second.control.pulled(1)
        second.control.give(.value("a"))
        await first.control.pulled(2)
        await second.control.pulled(2)
        #expect(first.control.pulls == 2)
        second.control.give(.value("b"))
        second.control.give(.end)
        let outcome = await reading.value
        #expect(outcome.values.elementsEqual([(1, "a"), (2, "b")], by: ==) && outcome.failures.isEmpty && outcome.late == 0)
        await first.control.stopped()
        await second.control.stopped()
    }

    @Test
    func `Triples end with the shortest source and cancel the others`() async {
        let (first, second, third) = (Driven<Int>(.value(1)), Driven<String>(.value("a")), Driven<Bool>(.value(true), .end))
        let outcome = await Outcome(first.zipped(with: second, third))
        #expect(outcome.values.elementsEqual([(1, "a", true)], by: ==) && outcome.failures.isEmpty && outcome.late == 0)
        await first.control.idle()
        await second.control.idle()
        await third.control.idle()
    }

    @Test
    func `A failure of the third of three sources ends the whole with it`() async {
        let third = Driven<Bool>(.failure("third"))
        let outcome = await Outcome(Driven<Int>(.value(1)).zipped(with: Driven<String>(.value("a")), third))
        #expect(outcome.values.isEmpty && outcome.failures == [.failed("third")] && outcome.late == 0)
    }

    @Test
    func `Any number of sources, each with its failure mapped to one type`() async {
        let zipped = Async.Sequence.Zip(
            Driven<Int>(.value(1), .value(2)).source { $0 },
            Produce(["a", "b"]).source(),
            Produce([true, false]).source(),
            Steps<Int>.Sendable(.upstream).source { (_: Steps<Int>.Fault) in Fault.failed("mapped") }
        )
        let outcome = await Outcome<(Int, String, Bool, Int), Fault>(zipped)
        #expect(outcome.values.elementsEqual([(1, "a", true, 0)], by: ==))
        #expect(outcome.failures == [.failed("mapped")] && outcome.late == 0)
    }

    @Test
    func `A failure at each place gives the pairs before it`() async {
        for place in 0..<3 {
            let failing = Driven<Int>()
            for value in 0..<place { failing.control.give(.value(value)) }
            failing.control.give(.failure("source"))
            let outcome = await Outcome(failing.zipped(with: Produce([0, 1, 2]).source()))
            #expect(outcome.values.elementsEqual((0..<place).map { ($0, $0) }, by: ==))
            #expect(outcome.failures == [.failed("source")] && outcome.late == 0)
        }
    }
}

extension Steps<Int> {
    struct Sendable: AsyncSequence, Swift::Sendable {
        let fault: Steps<Int>.Fault

        init(_ fault: Steps<Int>.Fault) { self.fault = fault }

        struct Iterator: AsyncIteratorProtocol {
            let fault: Steps<Int>.Fault
            var isFirst = true

            mutating func next(
                isolation actor: isolated (any Actor)? = #isolation
            ) async throws(Steps<Int>.Fault) -> Int? {
                guard isFirst else { throw fault }
                isFirst = false
                return 0
            }
        }

        func makeAsyncIterator() -> Iterator { Iterator(fault: fault) }
    }
}
