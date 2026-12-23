#if !hasFeature(Embedded)

    extension Async.Sequence {
        public enum Start: Hashable, Sendable {
            case reader

            case call
        }
    }

#endif
