#if !hasFeature(Embedded)

    import Lock
    import _Concurrency

    extension Async.Sequence {
        struct Permit: ~Copyable, Sendable {
            // SAFETY: signal() and shutdown() are synchronous and run on any thread, and a cancellation handler takes the waiting task out, so an actor cannot hold the state; the request and the waiting task change together, which an atomic cannot do.
            private let state: Lock<State>

            init(_ state: State = .asked) { self.state = Lock(state) }
        }
    }

    extension Async.Sequence.Permit {
        typealias Waiter = UnsafeContinuation<Bool, Never>

        var isShutdown: Bool {
            state.withLock { state in
                if case .shut = state { return true }
                return false
            }
        }

        func signal() {
            let waiter: Waiter? = unsafe state.withLock { state in
                switch state {
                case .idle: state = .asked

                case .waiting(let waiter, var others):
                    state = unsafe others.isEmpty ? .idle : .waiting(others.removeFirst(), then: others)
                    return unsafe waiter

                case .asked, .shut: break
                }
                return nil
            }
            unsafe Self.answer(waiter, true)
        }

        func shutdown() { release(to: .shut) }

        nonisolated(nonsending) func granted() async -> Bool {
            if take() { return true }
            return await withTaskCancellationHandler {
                await unsafe withUnsafeContinuation { continuation in
                    let answer: Bool? = state.withLock { state in
                        switch state {
                        case .asked:
                            state = .idle
                            return true

                        case .shut: return false

                        case .idle:
                            if Task.isCancelled { return false }
                            state = unsafe .waiting(continuation, then: [])
                            return nil

                        case .waiting(let first, let others):
                            if Task.isCancelled { return false }
                            state = unsafe .waiting(first, then: others + [continuation])
                            return nil
                        }
                    }
                    if let answer { unsafe continuation.resume(returning: answer) }
                }
            } onCancel: {
                release(to: .idle)
            }
        }

        private static func answer(_ waiter: Waiter?, _ isGranted: Bool) { unsafe waiter?.resume(returning: isGranted) }

        private func take() -> Bool {
            state.withLock { state in
                guard case .asked = state else { return false }
                state = .idle
                return true
            }
        }

        private func release(to next: State) {
            let (first, others): (Waiter?, [Waiter]) = unsafe state.withLock { state in
                guard case .waiting(let first, let others) = state else {
                    if case .shut = next { state = next }
                    return (nil, unsafe [])
                }
                state = next
                return unsafe (first, others)
            }
            unsafe Self.answer(first, false)
            for unsafe waiter in unsafe others { unsafe Self.answer(waiter, false) }
        }
    }

#endif
