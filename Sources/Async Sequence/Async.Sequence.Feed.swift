#if !hasFeature(Embedded)

    import Async_Channel
    import Async_Publication
    import Async_Semaphore
    import _Concurrency

    extension Async.Sequence {
        final class Feed<Value: Sendable, Failure: Swift.Error> {
            let signals: Async.Channel<Signal<Value, Failure>, Never>.Receiver.Shared
            let work: Task<Void, Never>

            init(_ run: @escaping @Sendable (Outlet<Value, Failure>) async -> Void) {
                let ends = Async.Channel<Signal<Value, Failure>, Never>.unbounded()
                let outlet = Outlet<Value, Failure>(ends.sender)
                self.signals = ends.receiver.share()
                self.work = Task {
                    await run(outlet)
                    outlet.offer(.over(nil))
                }
            }

            deinit { work.cancel() }
        }
    }

    extension Async.Sequence.Feed {
        func next() async throws(Failure) -> Async.Sequence.Signal<Value, Failure>? {
            let signal: Async.Sequence.Signal<Value, Failure>?
            do throws(Async.Channel<Async.Sequence.Signal<Value, Failure>, Never>.Interruption) {
                signal = try await signals.next()
            } catch { return nil }
            guard case .over(let error) = signal else { return signal }
            if let error { throw error }
            return nil
        }
    }

    extension Async.Sequence.Feed where Value == Void {
        convenience init<each Base: AsyncSequence & Sendable>(
            joining base: repeat Async.Sequence.Source<each Base, Failure>,
            into newest: repeat Async.Sequence.Newest<(each Base).Element>
        ) where repeat (each Base).Element: Sendable {
            var sources: [@Sendable (Async.Sequence.Outlet<Void, Failure>) async -> Failure?] = []
            for (base, demand, arrival) in repeat (each base, (each newest).demand, (each newest).arrival) {
                sources.append { outlet in
                    await outlet.forward(base, at: demand) { arrival.publish($0) }
                }
            }
            self.init { [sources] outlet in await outlet.join(sources) }
        }
    }

#endif
