#if !hasFeature(Embedded)

    import Async_Semaphore

    extension Async.Sequence {
        enum Signal<Value: Sendable>: Sendable {
            case value(Value, Async.Semaphore)
            case end(Async.Semaphore)
        }
    }

#endif
