import Async_Sequence
import Async_Sequence_Operators
import Synchronization

struct Driven<Element: Sendable>: AsyncSequence, Sendable {
    let control: Control

    init(_ steps: Step..., isDeaf: Bool = false) {
        control = Control(isDeaf: isDeaf)
        for step in steps { control.give(step) }
    }

    enum Step: Sendable {
        case value(Element)
        case failure(String)
        case end
    }

    struct Iterator: AsyncIteratorProtocol {
        let presence: Presence
    }

    final class Presence: Sendable {
        let control: Control

        init(_ control: Control) {
            self.control = control
            control.change { $0.running += 1 }
        }

        deinit { control.change { $0.running -= 1 } }
    }

    final class Control: Sendable {
        struct State {
            var steps: [Step] = []
            var waiting: CheckedContinuation<Step?, Never>?
            var pulls = 0
            var running = 0
            var watchers: [(condition: @Sendable (State) -> Bool, continuation: CheckedContinuation<Void, Never>)] = []
        }

        // SAFETY: a test gives a step, and a cancellation takes the waiting pull out, both synchronously; the steps, the pull and the counts change together.
        let state = Mutex(State())
        let isDeaf: Bool

        init(isDeaf: Bool) { self.isDeaf = isDeaf }
    }
}

enum Fault: Swift.Error, Equatable {
    case failed(String)
    case cancelled
}

extension Driven {
    func makeAsyncIterator() -> Iterator {
        Iterator(presence: Presence(control))
    }
}

extension Driven.Iterator {
    mutating func next(
        isolation actor: isolated (any Actor)? = #isolation
    ) async throws(Fault) -> Element? {
        switch await presence.control.take() {
        case .value(let value): return value
        case .failure(let name): throw .failed(name)
        case .end: return nil
        case nil: throw .cancelled
        }
    }
}

extension Driven.Control {
    var running: Int { state.withLock { $0.running } }
    var pulls: Int { state.withLock { $0.pulls } }

    func change(_ body: (inout State) -> Void) {
        let ready = state.withLock { state in
            body(&state)
            let ready = state.watchers.filter { $0.condition(state) }.map(\.continuation)
            state.watchers = state.watchers.filter { !$0.condition(state) }
            return ready
        }
        for continuation in ready { continuation.resume() }
    }

    func until(_ condition: @escaping @Sendable (State) -> Bool) async {
        await withCheckedContinuation { continuation in
            change { $0.watchers.append((condition, continuation)) }
        }
    }

    func pulled(_ count: Int) async {
        await until { $0.pulls >= count }
    }

    func stopped() async {
        await until { $0.pulls > 0 && $0.running == 0 }
    }

    func idle() async {
        await until { $0.running == 0 }
    }

    func give(_ step: Driven.Step) {
        let waiting = state.withLock { state -> CheckedContinuation<Driven.Step?, Never>? in
            defer { state.waiting = nil }
            if state.waiting == nil { state.steps.append(step) }
            return state.waiting
        }
        waiting?.resume(returning: step)
    }

    func take() async -> Driven.Step? {
        await withTaskCancellationHandler {
            await withCheckedContinuation { continuation in
                var now: Driven.Step??
                change { state in
                    state.pulls += 1
                    if Task.isCancelled, !isDeaf {
                        now = .some(nil)
                    } else if state.steps.isEmpty {
                        state.waiting = continuation
                    } else {
                        now = .some(state.steps.removeFirst())
                    }
                }
                if let now { continuation.resume(returning: now) }
            }
        } onCancel: {
            guard !isDeaf else { return }
            let waiting = state.withLock { state -> CheckedContinuation<Driven.Step?, Never>? in
                defer { state.waiting = nil }
                return state.waiting
            }
            waiting?.resume(returning: nil)
        }
    }
}
