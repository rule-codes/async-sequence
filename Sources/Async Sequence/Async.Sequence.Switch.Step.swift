#if !hasFeature(Embedded)

    extension Async.Sequence.Switch {
        enum Step: Sendable {
            case arrived(Segment)
            case failed(Base.Failure)
            case settled(Base.Failure?)
        }
    }

#endif
