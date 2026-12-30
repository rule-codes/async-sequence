#if !hasFeature(Embedded)

    import Async_Broadcast
    public import _Concurrency

    extension Async.Sequence.Shared {
        // swift-linter:disable:next domain nesting depth
        // REASON: an operator's iterator is the AsyncIteratorProtocol half of the AsyncSequence it is nested in.
        public struct Iterator {
            let reader: Async.Sequence.Shared<Base>.Reader

            var iterator: Async.Broadcast<Base.Element, Base.Failure>.Subscription.Iterator

            init(reader: Async.Sequence.Shared<Base>.Reader) {
                self.reader = reader
                self.iterator = reader.subscription.makeAsyncIterator()
            }
        }
    }

    extension Async.Sequence.Shared.Iterator: AsyncIteratorProtocol {
        public mutating func next(
            isolation actor: isolated (any Actor)? = #isolation
        ) async throws(Base.Failure) -> Base.Element? {
            guard !Task.isCancelled else { return nil }
            do throws(Async.Broadcast<Base.Element, Base.Failure>.Interruption) {
                return try await iterator.next()
            } catch {
                switch error {
                case .failed(let failure): throw failure
                case .cancelled: return nil
                }
            }
        }
    }

    extension Async.Sequence.Shared.Iterator: Swift.Sendable where Base: Swift.Sendable {}
#endif
