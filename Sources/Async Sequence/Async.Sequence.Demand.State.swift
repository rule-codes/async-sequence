#if !hasFeature(Embedded)
    import Lock
    import _Concurrency

    extension Async.Sequence.Demand {
        @safe
        enum State {
            case asked

            case idle

            case waiting(UnsafeContinuation<Bool, Never>)

            case shut
        }
    }
#endif
