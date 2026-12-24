#if !hasFeature(Embedded)

    extension Async.Sequence {
        package enum Measure: Sendable {
            case pause
            case stretch
            case rest
        }
    }

#endif
