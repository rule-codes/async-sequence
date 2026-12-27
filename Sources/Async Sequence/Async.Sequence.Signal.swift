#if !hasFeature(Embedded)

    extension Async.Sequence {
        enum Signal<Value: Sendable, Failure: Swift.Error>: Sendable {
            case value(Value, Async.Sequence.Demand)
            case end(Async.Sequence.Demand)
            case over(Failure?)
        }
    }

#endif
