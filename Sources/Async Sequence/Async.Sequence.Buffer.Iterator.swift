#if !hasFeature(Embedded)

    public import _Concurrency
    import Async_Channel

    extension Async.Sequence.Buffer {
        // swift-linter:disable:next domain nesting depth
        // REASON: an operator's iterator is the AsyncIteratorProtocol half of the AsyncSequence it is nested in.
        public struct Iterator {
            let ahead: Async.Sequence.Buffer<Base>.Ahead
        }
    }

    extension Async.Sequence.Buffer.Iterator: AsyncIteratorProtocol {
        public mutating func next(
            isolation actor: isolated (any Actor)? = #isolation
        ) async throws(Base.Failure) -> Base.Element? {
            do throws(Async.Channel<Base.Element, Base.Failure>.Interruption) {
                return try await ahead.receiver.next()
            } catch {
                switch error {
                case .failed(let failure): throw failure
                case .cancelled, .cut: return nil
                }
            }
        }
    }

#endif
