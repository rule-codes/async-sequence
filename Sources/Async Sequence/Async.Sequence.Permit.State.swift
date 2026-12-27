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
#endif
