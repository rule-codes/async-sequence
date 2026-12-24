#if Clock && !hasFeature(Embedded)
    public import Async_Sequence

    extension Async.Sequence {
        public enum Kept: Hashable, Sendable {
            case first

            case last
        }
    }
#endif
