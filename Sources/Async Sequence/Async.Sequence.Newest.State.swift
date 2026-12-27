#if !hasFeature(Embedded)

    extension Async.Sequence.Newest {
        struct State {
            var arrival: Value?
            var value: Value?
            var isEmpty = true
        }
    }

#endif
