import Synchronization

final class Feed: AsyncSequence, Sendable {
    enum Fault: Swift.Error, Equatable {
        case upstream
    }

    enum Step {
        case value(Int)
        case failure
        case end
    }

    struct Waiter {
        let condition: @Sendable (borrowing State) -> Bool
        let continuation: CheckedContinuation<Void, Never>
    }

    struct State {
        var steps: [Step]
        var waiters: [Waiter] = []
        var interrupted: Set<Int> = []
        var starts = 0
        var asked = 0
        var given = 0
        var ended = 0
        var cancelled = 0
        var left = 0
    }

    final class Visit: Sendable {
        let feed: Feed
        let number: Int

        init(feed: Feed) {
            self.feed = feed
            self.number = feed.change { state in
                state.starts += 1
                return state.starts
            }
        }

        deinit { feed.change { $0.left += 1 } }
    }

    struct Iterator: AsyncIteratorProtocol {
        let visit: Visit
        var position = 0
    }

    // SAFETY: a test adds elements and reads the counts synchronously while the source is read, so an actor cannot hold them; they change together, which an atomic cannot do.
    let state: Mutex<State>

    init(_ values: [Int] = [], then step: Step? = nil) {
        self.state = Mutex(State(steps: values.map(Step.value) + (step.map { [$0] } ?? [])))
    }
}

extension Feed {
    func makeAsyncIterator() -> Iterator { Iterator(visit: Visit(feed: self)) }

    func add(_ step: Step) { change { $0.steps.append(step) } }

    subscript(_ count: KeyPath<State, Int>) -> Int { state.withLock { $0[keyPath: count] } }

    func reach(_ condition: @escaping @Sendable (borrowing State) -> Bool) async {
        await withCheckedContinuation { continuation in
            change { $0.waiters.append(Waiter(condition: condition, continuation: continuation)) }
        }
    }

    @discardableResult
    func change<Result: Sendable>(_ body: (inout State) -> Result) -> Result {
        let (result, reached) = state.withLock { state in
            let result = body(&state)
            var reached: [CheckedContinuation<Void, Never>] = []
            var waiting: [Waiter] = []
            for waiter in state.waiters {
                if waiter.condition(state) { reached.append(waiter.continuation) } else { waiting.append(waiter) }
            }
            state.waiters = waiting
            return (result, reached)
        }
        for continuation in reached { continuation.resume() }
        return result
    }
}

extension Feed.Iterator {
    mutating func next(
        isolation actor: isolated (any Actor)? = #isolation
    ) async throws(Feed.Fault) -> Int? {
        let (feed, number, position) = (visit.feed, visit.number, position)
        feed.change { $0.asked += 1 }
        await withTaskCancellationHandler {
            await feed.reach { $0.steps.count > position || $0.interrupted.contains(number) }
        } onCancel: {
            _ = feed.change { $0.interrupted.insert(number).inserted }
        }
        let step = feed.change { state -> Feed.Step? in
            guard !state.interrupted.contains(number) else {
                state.cancelled += 1
                return nil
            }
            switch state.steps[position] {
            case .value: state.given += 1
            case .failure, .end: state.ended += 1
            }
            return state.steps[position]
        }
        self.position += 1
        switch step {
        case .value(let value): return value
        case .failure: throw .upstream
        case .end, nil: return nil
        }
    }
}
