#if !hasFeature(Embedded)

    extension Async.Sequence.Gather {
        enum Step: Sendable {
            case arrived(Async.Sequence.Signal<Arrival, Never>?)
            case woken(isDue: Bool)
            case ended(Base.Failure?)
            case silent(Base.Failure?)
        }
    }

#endif
