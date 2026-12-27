#if !hasFeature(Embedded)

    import _Concurrency

    extension Async.Sequence.Switch {
        enum Choice: Sendable {
            case sync(@Sendable (Base.Element) -> Segment)
            case async(@Sendable (Base.Element) async -> Segment)
        }
    }

    extension Async.Sequence.Switch.Choice {
        func callAsFunction(_ element: Base.Element) async -> Segment {
            switch self {
            case .sync(let f): f(element)
            case .async(let f): await f(element)
            }
        }
    }

#endif
