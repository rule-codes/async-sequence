#if !hasFeature(Embedded)

    public import Cardinal

    extension Async.Sequence {
        public enum Bound: Hashable, Sendable {
            case waiting(Cardinal)

            case oldest(Cardinal)

            case newest(Cardinal)

            case unbounded
        }
    }

#endif
