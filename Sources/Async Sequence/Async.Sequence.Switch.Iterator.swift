#if !hasFeature(Embedded)

    public import _Concurrency

    extension Async.Sequence.Switch {
        // swift-linter:disable:next domain nesting depth
        // REASON: an operator's iterator is the AsyncIteratorProtocol half of the AsyncSequence it is nested in.
        public struct Iterator {
            let base: Async.Sequence.Switch<Base, Segment>
            var feed: Async.Sequence.Feed<Segment.Element, Base.Failure>?
            var taken: Async.Sequence.Demand?

            init(base: Async.Sequence.Switch<Base, Segment>) {
                self.base = base
            }
        }
    }

    extension Async.Sequence.Switch.Iterator: AsyncIteratorProtocol {
        public mutating func next(
            isolation actor: isolated (any Actor)? = #isolation
        ) async throws(Base.Failure) -> Segment.Element? {
            let feed =
                self.feed
                ?? Async.Sequence.Feed { [base] outlet in
                    outlet.hold(
                        Task {
                            await base.run(into: outlet)
                            outlet.leave()
                        }
                    )
                }
            self.feed = feed
            taken?.permit.signal()
            taken = nil
            while let signal = try await feed.next() {
                guard case .value(let element, let demand) = signal, demand?.permit.isShutdown != true else { continue }
                taken = demand
                return element
            }
            return nil
        }
    }

#endif
