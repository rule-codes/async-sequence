#if !hasFeature(Embedded)

    import Async_Channel
    import Async_Publication
    import Async_Semaphore
    import _Concurrency

    extension Async.Sequence {
        final class Feed<Value: Sendable, Failure: Swift.Error> {
            let signals: Async.Channel<Signal<Value>?, Never>.Receiver.Shared
            let work: Task<Fault<Failure>?, Never>

            init(_ run: @escaping @Sendable (Outlet<Value>) async -> Fault<Failure>?) {
                let ends = Async.Channel<Signal<Value>?, Never>.unbounded()
                let outlet = Outlet<Value>(ends.sender)
                self.signals = ends.receiver.share()
                self.work = Task {
                    let fault = await run(outlet)
                    outlet.offer(nil)
                    return fault
                }
            }

            deinit { work.cancel() }
        }
    }

    extension Async.Sequence.Feed {
        func next() async throws(Failure) -> Async.Sequence.Signal<Value>? {
            do throws(Async.Channel<Async.Sequence.Signal<Value>?, Never>.Interruption) {
                if case .some(.some(let signal)) = try await signals.next() { return signal }
            } catch {}
            work.cancel()
            if let fault = await work.value { throw fault.error }
            return nil
        }

        func end() async throws(Failure) {
            work.cancel()
            if let fault = await work.value, fault.isOwn { throw fault.error }
        }
    }

    extension Async.Sequence.Feed where Value == Void {
        convenience init<each Base: AsyncSequence & Sendable>(
            joining base: repeat Async.Sequence.Source<each Base, Failure>,
            into newest: repeat Async.Sequence.Newest<(each Base).Element>
        ) where repeat (each Base).Element: Sendable {
            var sources: [@Sendable (Async.Sequence.Outlet<Void>) async -> Async.Sequence.Fault<Failure>?] = []
            for (base, demand, arrival) in repeat (each base, (each newest).demand, (each newest).arrival) {
                sources.append { outlet in
                    await outlet.forward(base, at: demand) { arrival.publish($0) }
                }
            }
            self.init { [sources] outlet in
                await Async.Sequence.Fault.first(of: sources.map { source in { await source(outlet) } })
            }
        }
    }

#endif
