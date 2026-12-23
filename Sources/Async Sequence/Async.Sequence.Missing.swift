#if !hasFeature(Embedded)

    extension Async.Sequence {
        struct Missing: Swift.Error {}
    }

#endif
