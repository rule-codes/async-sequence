#if !hasFeature(Embedded)

    import _Concurrency

    extension Async.Sequence {
        final class Feed<Value: Sendable, Failure: Swift.Error> {
            let outlet = Async.Sequence.Outlet<Value, Failure>()

            init(_ start: (Outlet<Value, Failure>) -> Void) {
                start(outlet)
                outlet.start()
            }

            deinit { outlet.close() }
        }
    }

    extension Async.Sequence.Feed {
        @inline(__always)
        nonisolated(nonsending) func next() async throws(Failure) -> Async.Sequence.Signal<Value, Failure>? {
            let signal = await outlet.next()
            guard case .over(let error) = signal else { return signal }
            if let error { throw error }
            return nil
        }
    }

    extension Async.Sequence.Feed where Value == Void {
        convenience init<each Base: AsyncSequence & Sendable>(
            joining base: repeat Async.Sequence.Source<each Base, Failure>,
            into newest: repeat Async.Sequence.Newest<(each Base).Element>,
            expecting count: Int = 0
        ) where repeat (each Base).Element: Sendable {
            self.init { outlet in
                outlet.expect(first: count)
                outlet.hold(
                    Task {
                        var left = 0
                        repeat (each newest).tally(&left)
                        repeat await outlet.join(each base, into: each newest, left: &left)
                    }
                )
            }
        }
    }

    extension Async.Sequence.Outlet where Value == Void {

        @inline(__always)
        func join<Base: AsyncSequence & Sendable>(
            _ source: Async.Sequence.Source<Base, Failure>,
            into newest: Async.Sequence.Newest<Base.Element>,
            left: inout Int
        ) async where Base.Element: Sendable {
            left -= 1
            if left == 0 {
                await join(source, into: newest)
            } else {
                hold(Task { await join(source, into: newest) })
            }
        }

        @inline(__always)
        func join<Base: AsyncSequence & Sendable>(
            _ source: Async.Sequence.Source<Base, Failure>,
            into newest: Async.Sequence.Newest<Base.Element>
        ) async where Base.Element: Sendable {
            let error = await source.base.drain(at: newest) { element in
                if isComplete(after: newest.arrive(element)) { offer(.value((), newest)) } else { newest.signal() }
            } ended: {
                offer(.end(newest))
            }
            leave(error.map(source.transform))
        }
    }

#endif
