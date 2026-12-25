#if !hasFeature(Embedded)

    import Async_Semaphore
    public import _Concurrency

    extension Async.Sequence {
        public struct Merge<Element: Sendable, Failure: Swift.Error>: Sendable {
            let sources: [@Sendable (Outlet<Element, Failure>) async -> Failure?]

            public init<First: AsyncSequence & Sendable, Second: AsyncSequence & Sendable>(
                first: First,
                second: Second
            )
            where First.Element == Element, Second.Element == Element, First.Failure == Failure, Second.Failure == Failure {
                self.sources = [Self.forwarding(first), Self.forwarding(second)]
            }

            public init<First: AsyncSequence & Sendable, Second: AsyncSequence & Sendable, Third: AsyncSequence & Sendable>(
                first: First,
                second: Second,
                third: Third
            )
            where
                First.Element == Element,
                Second.Element == Element,
                Third.Element == Element,
                First.Failure == Failure,
                Second.Failure == Failure,
                Third.Failure == Failure
            {
                self.sources = [Self.forwarding(first), Self.forwarding(second), Self.forwarding(third)]
            }
        }
    }

    extension Async.Sequence.Merge: AsyncSequence {
        public func makeAsyncIterator() -> Async.Sequence.Sealed<Iterator> {
            Async.Sequence.Sealed(Iterator(base: self))
        }
    }

    extension Async.Sequence.Merge {
        private static func forwarding<Source: AsyncSequence & Sendable>(
            _ source: Source
        ) -> @Sendable (Async.Sequence.Outlet<Element, Failure>) async -> Failure?
        where Source.Element == Element, Source.Failure == Failure {
            { outlet in await outlet.forward(source, at: Async.Semaphore(capacity: .one)) { $0 } }
        }

        func start() -> Async.Sequence.Feed<Element, Failure> {
            Async.Sequence.Feed { [sources] outlet in await outlet.join(sources) }
        }
    }

#endif
