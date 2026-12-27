#if !hasFeature(Embedded)

    import Buffer
    import Buffer_Ring
    import Deque
    import Memory
    import Storage
    import _Concurrency

    extension Async.Sequence.Outlet {
        @safe
        struct State: ~Copyable {
            var kept: Kept?
            var held: UInt = 0
            var reader: UnsafeContinuation<Async.Sequence.Signal<Value, Failure>?, Never>?
            var works = Works()
            var running = 0
            var missing = 0
            var isStarted = false
            var isOver = false
        }
    }

    extension Async.Sequence.Outlet.State {
        typealias Kept = Deque<Buffer<Storage<Memory.Allocator<Memory.Heap>>.Contiguous<Async.Sequence.Signal<Value, Failure>>>.Ring>

        var isLast: Bool { isStarted && running == 0 }

        mutating func take() -> Async.Sequence.Signal<Value, Failure>? {
            guard let signal = kept?.take(from: .front) else { return nil }
            held -= 1
            return signal
        }

        mutating func keep(_ signal: Async.Sequence.Signal<Value, Failure>) {
            if kept == nil { kept = Deque(minimumCapacity: 4) }
            kept?.push(signal, to: .back)
            held += 1
        }

        mutating func keep(_ signal: Async.Sequence.Signal<Value, Failure>, within bound: Async.Sequence.Bound) -> Bool {
            switch bound {
            case .waiting(let count), .oldest(let count):
                guard held < max(1, UInt(count)) else { return false }

            case .newest(let count):
                if held >= max(1, UInt(count)) { _ = take() }

            case .unbounded: break
            }
            keep(signal)
            return true
        }

        mutating func end() -> Async.Sequence.Outlet<Value, Failure>.Works {
            isOver = true
            defer { works = Async.Sequence.Outlet<Value, Failure>.Works() }
            return works
        }
    }

#endif
