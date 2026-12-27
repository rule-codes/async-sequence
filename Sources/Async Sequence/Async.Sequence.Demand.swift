#if !hasFeature(Embedded)

    import Lock
    import _Concurrency

    extension Async.Sequence {
        final class Demand: Sendable {
            // SAFETY: signal() and shutdown() are synchronous and run on any thread, and a cancellation handler takes the waiting task out, so an actor cannot hold the state; the request and the waiting task change together, which an atomic cannot do.
            private let state = Lock<State>(.asked)
        }
    }

    extension Async.Sequence.Demand {
        var isShutdown: Bool {
            state.withLock { state in
                if case .shut = state { return true }
                return false
            }
        }

        func signal() {
            let waiter: UnsafeContinuation<Bool, Never>? = unsafe state.withLock { state in
                switch state {
                case .idle: state = .asked

                case .waiting(let waiter):
                    state = .idle
                    return unsafe waiter

                case .asked, .shut: break
                }
                return nil
            }
            unsafe waiter?.resume(returning: true)
        }

        func shutdown() {
            let waiter: UnsafeContinuation<Bool, Never>? = unsafe state.withLock { state in
                defer { state = .shut }
                guard case .waiting(let waiter) = state else { return nil }
                return unsafe waiter
            }
            unsafe waiter?.resume(returning: false)
        }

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

                        case .idle, .waiting:
                            if Task.isCancelled { return false }
                            state = unsafe .waiting(continuation)
                            return nil
                        }
                    }
                    if let answer { unsafe continuation.resume(returning: answer) }
                }
            } onCancel: {
                cancel()
            }
        }

        private func take() -> Bool {
            state.withLock { state in
                guard case .asked = state else { return false }
                state = .idle
                return true
            }
        }

        private func cancel() {
            let waiter: UnsafeContinuation<Bool, Never>? = unsafe state.withLock { state in
                guard case .waiting(let waiter) = state else { return nil }
                state = .idle
                return unsafe waiter
            }
            unsafe waiter?.resume(returning: false)
        }
    }

#endif
