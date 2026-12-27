#if !hasFeature(Embedded)

    extension Async.Sequence {
        enum Signal<Value: Sendable, Failure: Swift.Error>: Sendable {
            case value(Value, (any Async.Sequence.Demand)? = nil)
            case end(any Async.Sequence.Demand)
            case over(Failure?)
        }
    }

#endif
