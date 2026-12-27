#if !hasFeature(Embedded)

    import _Concurrency

    extension Async.Sequence.Switch {
        struct Turn {
            let demand: Async.Sequence.Demand
            let work: Task<Void, Never>

            init(
                _ segment: Segment,
                into outlet: Async.Sequence.Outlet<Segment.Element, Base.Failure>,
                reporting steps: Async.Sequence.Outlet<Step, Never>
            ) {
                let demand = Async.Sequence.Demand()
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
            demand.permit.shutdown()
            work.cancel()
        }
    }

#endif
