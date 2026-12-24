#if !hasFeature(Embedded)

    extension Async.Sequence.Gather {
        enum Arrival: Sendable {
            case element(Base.Element)
            case signal
        }
    }

#endif
