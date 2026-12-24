#if !hasFeature(Embedded)

    extension Async.Sequence.Switch {
        enum Step: Sendable {
            case arrived(Async.Sequence.Signal<Segment, Never>?)
            case ended(Base.Failure?)
            case settled(Turn, Base.Failure?)
        }
    }

#endif
