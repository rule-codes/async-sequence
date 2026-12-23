#if !hasFeature(Embedded)

    import Async_Publication
    import Async_Semaphore
    import _Concurrency

    extension Async.Sequence {
        final class Newest<Value: Sendable> {
            // SAFETY: the permit guards no state: it is the reader's request for one more element, for which the source's task waits.
            let demand = Async.Semaphore(capacity: .one)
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
