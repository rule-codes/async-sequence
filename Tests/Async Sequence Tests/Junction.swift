import Async_Sequence
import Async_Sequence_Operators

enum Junction: CaseIterable, Sendable {
    case merge
    case zip
    case combine
    case latest
    case sample
    case `switch`
}

struct Joined: AsyncSequence {
    let make: () -> Pull

    typealias Pull = nonisolated(nonsending) () async throws(Fault) -> [Int]?

    init<Base: AsyncSequence>(_ base: Base, _ values: @escaping (Base.Element) -> [Int])
    where Base.Failure == Fault {
        make = {
            var iterator = base.makeAsyncIterator()
            return { () async throws(Fault) in try await iterator.next(isolation: #isolation).map(values) }
        }
    }

    struct Iterator: AsyncIteratorProtocol {
        let pull: Pull

        mutating func next(
            isolation actor: isolated (any Actor)? = #isolation
        ) async throws(Fault) -> [Int]? {
            try await pull()
        }
    }

    func makeAsyncIterator() -> Iterator { Iterator(pull: make()) }
}

extension Junction {
    func ready(_ first: Driven<Int>, _ second: Driven<Int>) {
        second.control.give(.value(2))
        guard self == .latest || self == .sample else { return first.control.give(.value(1)) }
        Task {
            await second.control.pulled(2)
            first.control.give(.value(1))
        }
    }

    func callAsFunction(_ first: Driven<Int>, _ second: Driven<Int>) -> Joined {
        switch self {
        case .merge: Joined(first.merged(with: second)) { [$0] }
        case .zip: Joined(first.zipped(with: second)) { [$0.0, $0.1] }
        case .combine: Joined(first.combined(with: second)) { [$0.0, $0.1] }
        case .latest: Joined(first.latest(from: second)) { [$0.0, $0.1] }
        case .sample: Joined(second.sampled(on: first)) { [$0] }
        case .switch: Joined(second.switching { _ in first }) { [$0] }
        }
    }
}
