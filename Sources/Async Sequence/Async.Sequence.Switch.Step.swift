#if !hasFeature(Embedded)

    extension Async.Sequence.Switch {
        enum Step: Sendable {
            case arrived(Async.Sequence.Signal<Segment>?)
            case settled(Async.Sequence.Fault<Base.Failure>?)
        }
    }

#endif
