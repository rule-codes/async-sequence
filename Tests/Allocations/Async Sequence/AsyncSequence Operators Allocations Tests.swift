#if (os(macOS) || os(Linux)) && !DEBUG
    import Async_Sequence
    import Benchmark
    import Cardinal
    import Either
    import Testing

    enum Refusal: Swift.Error {
        case refused
    }

    struct Failable: AsyncSequence, Sendable {
        let start: Int

        struct Iterator: AsyncIteratorProtocol {
            var current: Int

            mutating func next(
                isolation actor: isolated (any Actor)? = #isolation
            ) async throws(Refusal) -> Int? {
                guard current > 0 else { return nil }
                defer { current -= 1 }
                return current
            }
        }

        func makeAsyncIterator() -> Iterator {
            Iterator(current: start)
        }
    }

    extension Allocations {
        @Test
        func `AsyncSequence operators without a closure`() {
            let base = Countdown(start: 3)
            let failable = Failable(start: 3)
            Self.record("AsyncSequence.concatenated(with:)", expected: 0) {
                Benchmark.consume(base.concatenated(with: base))
            }
            Self.record("AsyncSequence.interspersed(with: Element)", expected: 0) {
                Benchmark.consume(base.interspersed(with: 0))
            }
            Self.record("AsyncSequence.interspersed(with: Separator)", expected: 0) {
                Benchmark.consume(base.interspersed(with: base))
            }
            Self.record("AsyncSequence.pairs()", expected: 0) {
                Benchmark.consume(base.pairs())
            }
            Self.record("AsyncSequence.distinct", expected: 0) {
                Benchmark.consume(base.distinct)
            }
            Self.record("AsyncSequence.chunked(count:)", expected: 0) {
                Benchmark.consume(base.chunked(count: 2))
            }
            Self.record("Async.Sequence.Distinct.consecutive()", expected: 0) {
                Benchmark.consume(base.distinct.consecutive())
            }
        }

        @Test
        func `AsyncSequence folds, comparisons and boundaries`() {
            let base = Countdown(start: 3)
            let failable = Failable(start: 3)
            Self.record("AsyncSequence.scan(_: Output, _: (Output, Element) throws(Failure) -> Output)", expected: 0) {
                Benchmark.consume(base.scan(0) { (sum: Int, value: Int) in sum + value })
            }
            Self.record("AsyncSequence.scan(_: (Element, Element) throws(Failure) -> Element)", expected: 0) {
                Benchmark.consume(base.scan { (sum: Int, value: Int) in sum + value })
            }
            Self.record("AsyncSequence.scan(_: Output, _: (Output, Element) async throws(Failure) -> Output)", expected: 0) {
                Benchmark.consume(base.scan(0) { (sum: Int, value: Int) async in sum + value })
            }
            Self.record("AsyncSequence.scan(_: (Element, Element) async throws(Failure) -> Element)", expected: 0) {
                Benchmark.consume(base.scan { (sum: Int, value: Int) async in sum + value })
            }
            Self.record("Async.Sequence.Distinct.consecutive(by: (Base.Element, Base.Element) throws(Base.Failure) -> Bool)", expected: 0) {
                Benchmark.consume(base.distinct.consecutive { (last: Int, next: Int) in last == next })
            }
            Self.record("Async.Sequence.Distinct.consecutive(by: (Base.Element, Base.Element) async throws(Base.Failure) -> Bool)", expected: 0) {
                Benchmark.consume(base.distinct.consecutive { (last: Int, next: Int) async in last == next })
            }
            Self.record("AsyncSequence.chunked(by: (Element, Element) throws(Failure) -> Bool)", expected: 0) {
                Benchmark.consume(base.chunked { (last: Int, next: Int) in last < next })
            }
            Self.record("AsyncSequence.chunked(by: (Element, Element) async throws(Failure) -> Bool)", expected: 0) {
                Benchmark.consume(base.chunked { (last: Int, next: Int) async in last < next })
            }
            Self.record("AsyncSequence.failure(map:)", expected: 0) {
                Benchmark.consume(failable.failure { (_: Refusal) in Refusal.refused })
            }
        }

        @Test(.timeLimit(.minutes(1)))
        func `The new iterators advance`() async {
            let base = Countdown(start: 3)
            let sealed = base.concatenated(with: base)
            var sealedIterator = sealed.makeAsyncIterator()
            await Self.record("Async.Sequence.Sealed.next(isolation:)", expected: 0) {
                Benchmark.consume(await sealedIterator.next())
            }
            let concatenation = base.concatenated(with: base)
            Self.record("Async.Sequence.Concatenation.makeAsyncIterator()", expected: 0) { Benchmark.consume(concatenation.makeAsyncIterator()) }
            var concatenationIterator = concatenation.makeAsyncIterator()
            await Self.record("Async.Sequence.Concatenation.Iterator.next(isolation:)", expected: 0) {
                Benchmark.consume(await concatenationIterator.next())
            }
            let interspersion = base.interspersed(with: 0)
            Self.record("Async.Sequence.Interspersion.makeAsyncIterator()", expected: 0) { Benchmark.consume(interspersion.makeAsyncIterator()) }
            var interspersionIterator = interspersion.makeAsyncIterator()
            await Self.record("Async.Sequence.Interspersion.Iterator.next(isolation:)", expected: 0) {
                Benchmark.consume(await interspersionIterator.next())
            }
            let pairs = base.pairs()
            Self.record("Async.Sequence.Pairs.makeAsyncIterator()", expected: 0) { Benchmark.consume(pairs.makeAsyncIterator()) }
            var pairsIterator = pairs.makeAsyncIterator()
            await Self.record("Async.Sequence.Pairs.Iterator.next(isolation:)", expected: 0) {
                Benchmark.consume(await pairsIterator.next())
            }
            let consecutive = base.distinct.consecutive()
            Self.record("Async.Sequence.Distinct.Consecutive.makeAsyncIterator()", expected: 0) { Benchmark.consume(consecutive.makeAsyncIterator()) }
            var consecutiveIterator = consecutive.makeAsyncIterator()
            await Self.record("Async.Sequence.Distinct.Consecutive.Iterator.next(isolation:)", expected: 0) {
                Benchmark.consume(await consecutiveIterator.next())
            }
            let scan = base.scan(0) { (sum: Int, value: Int) in sum + value }
            Self.record("Async.Sequence.Scan.makeAsyncIterator()", expected: 0) { Benchmark.consume(scan.makeAsyncIterator()) }
            var scanIterator = scan.makeAsyncIterator()
            await Self.record("Async.Sequence.Scan.Iterator.next(isolation:)", expected: 0) {
                Benchmark.consume(await scanIterator.next())
            }
            let transducer = Async.Sequence.Transducer<Int, Int, Int>(
                initial: { 0 },
                step: { element, sum in
                    sum += element
                    return []
                },
                complete: { _ in [] }
            )
            Self.record("AsyncSequence.transduced(by:)", expected: 0) { Benchmark.consume(base.transduced(by: transducer)) }
            let transduction = base.transduced(by: transducer)
            Self.record("Async.Sequence.Transduction.makeAsyncIterator()", expected: 0) { Benchmark.consume(transduction.makeAsyncIterator()) }
            var transductionIterator = transduction.makeAsyncIterator()
            await Self.record("Async.Sequence.Transduction.Iterator.next(isolation:)", expected: 0) {
                Benchmark.consume(await transductionIterator.next())
            }
            let elements = (0..<3).async
            Self.record("Async.Sequence.Elements.makeAsyncIterator()", expected: 0) { Benchmark.consume(elements.makeAsyncIterator()) }
            var elementsIterator = elements.makeAsyncIterator()
            await Self.record("Async.Sequence.Elements.Iterator.next(isolation:)", expected: 0) {
                Benchmark.consume(await elementsIterator.next())
            }
            let failing = Failable(start: 3).failure { (_: Refusal) in Refusal.refused }
            Self.record("Async.Sequence.Failing.makeAsyncIterator()", expected: 0) { Benchmark.consume(failing.makeAsyncIterator()) }
            var failingIterator = failing.makeAsyncIterator()
            await Self.record("Async.Sequence.Failing.Iterator.next(isolation:)", expected: 0) {
                do throws(Refusal) {
                    Benchmark.consume(try await failingIterator.next())
                } catch {
                    Benchmark.consume(error)
                }
            }
        }
    }
#endif
