#if !hasFeature(Embedded)

    import Async_Broadcast
    import Cardinal
    import Lock

    extension Async.Sequence.Shared {
        // swift-linter:disable:next domain nesting depth
        // REASON: the hub depends on the element and failure types of the shared sequence it is nested in.
        final class Hub: Sendable {
            let base: Base

            let start: Async.Sequence.Start

            let replay: Cardinal

            let bound: Async.Broadcast<Base.Element, Base.Failure>.Bound

            let onLoss: (@Sendable (Async.Broadcast<Base.Element, Base.Failure>.Loss) -> Void)?

            // SAFETY: a reader comes in makeAsyncIterator and leaves in a deinit, which are synchronous, so an actor cannot hold the run; the count of readers and the task change together, which an atomic cannot do.
            let run: Lock<Async.Sequence.Shared<Base>.Run?> = Lock(nil)

            init(
                base: Base,
                start: Async.Sequence.Start,
                replay: Cardinal,
                bound: Async.Broadcast<Base.Element, Base.Failure>.Bound,
                onLoss: (@Sendable (Async.Broadcast<Base.Element, Base.Failure>.Loss) -> Void)?
            ) {
                self.base = base
                self.start = start
                self.replay = replay
                self.bound = bound
                self.onLoss = onLoss
            }

            deinit { run.withLock { $0?.task }?.cancel() }
        }
    }

    extension Async.Sequence.Shared.Hub {
        func join() -> Async.Sequence.Shared<Base>.Reader {
            run.withLock { run in
                var current = run ?? fresh()
                current.readers += 1
                let reader = Async.Sequence.Shared<Base>.Reader(hub: self, broadcast: current.broadcast)
                if start == .reader { current.start(base) }
                run = current
                return reader
            }
        }

        func begin() {
            run.withLock { run in
                var current = run ?? fresh()
                current.start(base)
                run = current
            }
        }

        func leave(_ broadcast: Async.Broadcast<Base.Element, Base.Failure>) {
            let task = run.withLock { run -> Task<Void, Never>? in
                guard var current = run, current.broadcast === broadcast else { return nil }
                current.readers -= 1
                let isLeft = current.readers == 0 && !broadcast.isFinished
                run = isLeft ? nil : current
                return isLeft ? current.task : nil
            }
            task?.cancel()
        }

        private func fresh() -> Async.Sequence.Shared<Base>.Run {
            Async.Sequence.Shared<Base>.Run(broadcast: Async.Broadcast(replay: replay, bound: bound, onLoss: onLoss))
        }
    }

#endif
