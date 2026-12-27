#if !hasFeature(Embedded)
    import _Concurrency

    extension Async.Sequence.Permit {
        @safe
        enum State {
            case asked

            case idle

            case waiting(Waiter, then: [Waiter])

            case shut
        }
    }

    extension Async.Sequence.Permit.State {
        mutating func wait(_ waiter: Async.Sequence.Permit.Waiter) {
            self =
                if case .waiting(let first, let others) = self {
                    unsafe .waiting(first, then: others + [waiter])
                } else {
                    unsafe .waiting(waiter, then: [])
                }
        }
    }
#endif
