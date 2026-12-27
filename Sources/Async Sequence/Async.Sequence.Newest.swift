#if !hasFeature(Embedded)

    import Async_Publication
    import _Concurrency

    extension Async.Sequence {
        final class Newest<Value: Sendable> {
            let demand = Async.Sequence.Demand()
            let arrival = Async.Publication<Value>()
            var value: Value?

            init() {}
        }
    }

    extension Async.Sequence.Newest {
        convenience init<Base: AsyncSequence, Failure: Swift.Error>(
            for _: Async.Sequence.Source<Base, Failure>
        ) where Base.Element == Value {
            self.init()
        }

        func advance() {
            value = arrival.take() ?? value
        }

        func current() throws(Async.Sequence.Missing) -> Value {
            guard let value else { throw Async.Sequence.Missing() }
            return value
        }
    }

#endif
