#if !hasFeature(Embedded)

    import Lock
    import _Concurrency

    extension Async.Sequence {
        final class Outlet<Value: Sendable, Failure: Swift.Error>: Sendable {
            // SAFETY: a deinit closes the outlet and a cancellation handler takes the waiting reader out, both synchronously, so an actor cannot hold the state; the signals, the reader and the tasks change together, which an atomic cannot do.
            private let state = Lock(State())

            let room = Async.Sequence.Permit()
        }
    }

    extension Async.Sequence.Outlet {
        typealias Reader = UnsafeContinuation<Async.Sequence.Signal<Value, Failure>?, Never>

        func start() {
            settle { state in
                state.isStarted = true
                return state.isLast ? .some(nil) : nil
            }
        }

        func expect(first count: Int) {
            state.withLock { $0.missing = count }
        }

        func isComplete(after isFirst: Bool) -> Bool {
            state.withLock { state in
                if isFirst, state.missing > 0 { state.missing -= 1 }
                return state.missing == 0
            }
        }

        func hold(_ start: @autoclosure () -> Task<Void, Never>) {
            state.withLock { $0.running += 1 }
            let work = start()
            let isLate = state.withLock { state in
                if !state.isOver { state.works.append(work) }
                return state.isOver
            }
            if isLate { work.cancel() }
        }

        func leave(_ error: Failure? = nil) {
            settle { state in
                state.running -= 1
                return state.isLast || error != nil ? .some(error) : nil
            }
        }

        func finish(_ error: Failure?) {
            settle { _ in .some(error) }
        }

        private func settle(_ change: (inout State) -> Failure??) {
            let (reader, works, end) = unsafe state.withLock { state -> (Reader?, Works, Failure?) in
                guard let end = change(&state), !state.isOver else { return (nil, Works(), nil) }
                let reader = unsafe state.reader.take()
                if unsafe reader == nil { state.keep(.over(end)) }
                return unsafe (reader, state.end(), end)
            }
            works.cancel()
            unsafe reader?.resume(returning: .over(end))
        }

        func close() {
            var kept: State.Kept?
            let (reader, works) = unsafe state.withLock { state -> (Reader?, Works) in
                swap(&kept, &state.kept)
                state.held = 0
                return unsafe (state.reader.take(), state.end())
            }
            works.cancel()
            unsafe reader?.resume(returning: nil)
        }

        @discardableResult
        func offer(_ signal: Async.Sequence.Signal<Value, Failure>, within bound: Async.Sequence.Bound = .unbounded) -> Bool {
            let (reader, isTaken) = unsafe state.withLock { state -> (Reader?, Bool) in
                guard !state.isOver else { return (nil, true) }
                if let reader = unsafe state.reader.take() { return unsafe (reader, true) }
                return (nil, state.keep(signal, within: bound))
            }
            unsafe reader?.resume(returning: signal)
            return isTaken
        }

        @inline(__always)
        nonisolated(nonsending) func next() async -> Async.Sequence.Signal<Value, Failure>? {
            guard !Task.isCancelled else { return nil }
            if let signal = state.withLock({ $0.take() }) { return signal }
            return await withTaskCancellationHandler {
                await unsafe withUnsafeContinuation { (reader: Reader) in
                    let answer: Async.Sequence.Signal<Value, Failure>?? = state.withLock { state in
                        if let signal = state.take() { return .some(signal) }
                        if state.isOver || Task.isCancelled { return .some(nil) }
                        unsafe state.reader = reader
                        return nil
                    }
                    if let answer { unsafe reader.resume(returning: answer) }
                }
            } onCancel: {
                let reader = unsafe state.withLock { unsafe $0.reader.take() }
                unsafe reader?.resume(returning: nil)
            }
        }

        @inline(__always)
        func pull<Source: AsyncSequence & Sendable>(_ source: Source) async where Source.Element == Value, Source.Failure == Failure {
            leave(await forward(source, at: Async.Sequence.Request()) { $0 })
        }

        @inline(__always)
        func forward<Source: AsyncSequence & Sendable>(
            _ source: Source,
            at demand: some Async.Sequence.Demand,
            _ value: @Sendable (Source.Element) async -> Value
        ) async -> Source.Failure? {
            await source.drain(at: demand) { element in
                offer(.value(await value(element), demand))
            } ended: {
                offer(.end(demand))
            }
        }
    }

#endif
