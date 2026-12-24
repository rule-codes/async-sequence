#if Clock && !hasFeature(Embedded)
    public import Async_Sequence

    extension Async.Sequence {
        public enum Missed: Hashable, Sendable {
            case skipped

            case given
        }
    }
#endif
