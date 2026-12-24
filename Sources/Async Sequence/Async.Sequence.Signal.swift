#if !hasFeature(Embedded)

    import Async_Semaphore

    extension Async.Sequence {
        enum Signal<Value: Sendable, Failure: Swift.Error>: Sendable {
            case value(Value, Async.Semaphore)
            case end(Async.Semaphore)
            case over(Failure?)
        }
    }

#endif
