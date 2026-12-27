#if !hasFeature(Embedded)

    public import _Concurrency

    extension Async.Sequence {
        public struct Merge<Element: Sendable, Failure: Swift.Error>: Sendable {
            let start: @Sendable (Outlet<Element, Failure>) -> Void

            public init<First: AsyncSequence & Sendable, Second: AsyncSequence & Sendable>(
                first: First,
                second: Second
            )
            where First.Element == Element, Second.Element == Element, First.Failure == Failure, Second.Failure == Failure {
                self.start = { outlet in
                    outlet.hold(
                        Task {
                            outlet.hold(Task { await outlet.pull(second) })
                            await outlet.pull(first)
                        }
                    )
                }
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
                self.start = { outlet in
                    outlet.hold(
                        Task {
                            outlet.hold(Task { await outlet.pull(second) })
                            outlet.hold(Task { await outlet.pull(third) })
                            await outlet.pull(first)
                        }
                    )
                }
            }
        }
    }

    extension Async.Sequence.Merge: AsyncSequence {
        public func makeAsyncIterator() -> Iterator {
            Iterator(base: self)
        }
    }

#endif
