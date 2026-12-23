#if !hasFeature(Embedded)

    import Async_Broadcast

    extension Async.Sequence.Shared {
        // swift-linter:disable:next domain nesting depth
        // REASON: a reader depends on the element and failure types of the shared sequence it is nested in.
        final class Reader: Sendable {
            let hub: Async.Sequence.Shared<Base>.Hub

            let broadcast: Async.Broadcast<Base.Element, Base.Failure>

            let subscription: Async.Broadcast<Base.Element, Base.Failure>.Subscription

            init(hub: Async.Sequence.Shared<Base>.Hub, broadcast: Async.Broadcast<Base.Element, Base.Failure>) {
                self.hub = hub
                self.broadcast = broadcast
                self.subscription = broadcast.subscribe()
            }

            deinit { hub.leave(broadcast) }
        }
    }

#endif
