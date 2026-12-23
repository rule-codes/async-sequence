#if !hasFeature(Embedded)

    import Async_Semaphore
    import _Concurrency

    extension Async.Sequence.Switch {
        struct Turn: Sendable {
            let demand: Async.Semaphore
            let work: Task<Async.Sequence.Fault<Base.Failure>?, Never>

            init(_ segment: Segment, into outlet: Async.Sequence.Outlet<Segment.Element>) {
                // SAFETY: the permit guards no state: it is the reader's request for one more element, for which the segment's task waits.
                let demand = Async.Semaphore(capacity: .one)
                self.demand = demand
                self.work = Task { await outlet.forward(segment, at: demand) { $0 } }
            }
        }
    }

    extension Async.Sequence.Switch.Turn {
        func end() {
            demand.shutdown()
            work.cancel()
        }

        func settled() async -> Async.Sequence.Fault<Base.Failure>? {
            let fault = await withTaskCancellationHandler {
                await work.value
            } onCancel: {
                work.cancel()
            }
            guard let fault, fault.isOwn || !demand.isShutdown else { return nil }
            return fault
        }
    }

#endif
