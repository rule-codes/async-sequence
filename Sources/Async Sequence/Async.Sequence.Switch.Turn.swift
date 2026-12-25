#if !hasFeature(Embedded)

    import Async_Semaphore
    import _Concurrency

    extension Async.Sequence.Switch {
        struct Turn {
            let demand: Async.Semaphore
            let work: Task<Void, Never>

            init(
                _ segment: Segment,
                into outlet: Async.Sequence.Outlet<Segment.Element, Base.Failure>,
                reporting steps: Async.Sequence.Outlet<Step, Never>
            ) {
                // SAFETY: the permit guards no state: it is the reader's request for one more element, for which the segment's task waits.
                let demand = Async.Semaphore(capacity: .one)
                self.demand = demand
                self.work = Task {
                    let error = await outlet.forward(segment, at: demand) { $0 }
                    steps.offer(.value(.settled(error), demand))
                }
            }
        }
    }

    extension Async.Sequence.Switch.Turn {
        func end() {
            demand.shutdown()
            work.cancel()
        }
    }

#endif
