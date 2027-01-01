import Async_Sequence
import Standard_Library_Extensions_Test_Support
import Testing

@Suite(.hang)
struct `Async.Sequence.Witness Tests` {
    enum Refusal: Swift.Error, Equatable {
        case wrapped(Fault)
    }

    @Test
    func `A source that fails gives its elements and then its failure, mapped`() async {
        let witness = Async.Sequence.Witness<Int, Refusal>(Driven<Int>(.value(1), .value(2), .failure("source")), transform: Refusal.wrapped)
        let outcome = await Outcome<Int, Refusal>(witness)
        #expect(outcome.values == [1, 2] && outcome.failures == [.wrapped(.failed("source"))] && outcome.late == 0)
    }

    @Test
    func `A source that ends ends the witness and is let go`() async {
        let source = Driven<Int>(.value(1), .end)
        var iterator = Async.Sequence.Witness<Int, Refusal>(source, transform: Refusal.wrapped).makeAsyncIterator()
        var values: [Int] = []
        var failures: [Refusal] = []
        do throws(Refusal) {
            while let value = try await iterator.next(isolation: #isolation) { values.append(value) }
        } catch {
            failures.append(error)
        }
        #expect(values == [1] && failures.isEmpty)
        #expect(source.control.running == 0)
    }

    @Test
    func `A closure that fails throws once and then gives nothing`() async {
        let witness = Async.Sequence.Witness<Int, Fault> {
            .init { () async throws(Fault) -> Int? in throw .failed("closure") }
        }
        let outcome = await Outcome<Int, Fault>(witness)
        #expect(outcome.values.isEmpty && outcome.failures == [.failed("closure")] && outcome.late == 0)
    }

    @Test
    func `A closure is not asked again after it gave nothing`() async {
        let source = Driven<Int>.Control(isDeaf: false)
        source.give(.end)
        source.give(.value(1))
        let witness = Async.Sequence.Witness<Int, Never> {
            .init {
                guard case .value(let value) = await source.take() else { return nil }
                return value
            }
        }
        let outcome = await Outcome<Int, Never>(witness)
        #expect(outcome.values.isEmpty && outcome.late == 0 && source.pulls == 1)
    }

    @Test
    func `A cancelled reader gets the failure the source throws, not an end`() async {
        let source = Driven<Int>(.value(1))
        let witness = Async.Sequence.Witness<Int, Refusal>(source, transform: Refusal.wrapped)
        let reading = Task { await Outcome<Int, Refusal>(witness) }
        await source.control.pulled(2)
        reading.cancel()
        let outcome = await reading.value
        #expect(outcome.values == [1] && outcome.failures == [.wrapped(.cancelled)] && outcome.late == 0)
    }

    @Test
    func `Each reading starts again from the first element`() async {
        let witness = Async.Sequence.Witness<Int, Refusal>(Steps([1, 2, 3], failing: 2), transform: { _ in .wrapped(.failed("steps")) })
        let first = await Outcome<Int, Refusal>(witness)
        let second = await Outcome<Int, Refusal>(witness)
        #expect(first.values == [1, 2] && second.values == [1, 2])
        #expect(first.failures == [.wrapped(.failed("steps"))] && second.failures == [.wrapped(.failed("steps"))])
    }

    @Test
    func `Two readers at once each read every element`() async {
        let witness = Async.Sequence.Witness<Int, Refusal>(Steps([1, 2, 3]), transform: { _ in .wrapped(.failed("steps")) })
        async let first = Outcome<Int, Refusal>(witness)
        async let second = Outcome<Int, Refusal>(witness)
        let outcomes = await [first, second]
        #expect(outcomes.allSatisfy { $0.values == [1, 2, 3] && $0.failures.isEmpty })
    }

    @Test(arguments: [[], [1], [1, 2, 3]])
    func `An array gives its elements in order, to each reading from the first`(elements: [Int]) async {
        let witness = Async.Sequence.Witness<Int, Refusal>(elements)
        let first = await Outcome<Int, Refusal>(witness)
        let second = await Outcome<Int, Refusal>(witness)
        #expect(first.values == elements && second.values == elements)
        #expect(first.failures.isEmpty && second.failures.isEmpty && first.late == 0)
    }

    @Test
    func `A cancelled reader of an array still gets every element, not an early end`() async {
        let witness = Async.Sequence.Witness<Int, Refusal>([1, 2, 3])
        let values = await withTaskGroup(of: [Int].self) { group in
            group.cancelAll()
            group.addTask { await Outcome<Int, Refusal>(witness).values }
            return await group.next()
        }
        #expect(values == [1, 2, 3])
    }
}
