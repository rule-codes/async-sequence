#if !hasFeature(Embedded)

    extension Async.Sequence.Gather {
        enum Step: Sendable {
            case arrived(Async.Sequence.Signal<Arrival>?)
            case woken(isDue: Bool)
            case ended(Async.Sequence.Fault<Base.Failure>?)
            case silent(Async.Sequence.Fault<Base.Failure>?)
        }
    }

#endif
