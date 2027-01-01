import Async_Sequence
import Async_Sequence_Operators
import Standard_Library_Extensions_Test_Support
import Testing

enum `Async.Sequence.Reference Tests` {}

extension `Async.Sequence.Reference Tests` {
    fileprivate final class Reference {
        let value: Int

        init(_ value: Int) {
            self.value = value
        }
    }

    @MainActor
    @Suite(.hang)
    struct `Every operator runs on the main actor with a value that is not Sendable` {
        private let source = Steps([1, 1, 2, 3].map(Reference.init))
        private let end = Reference(0)

        private func values<Source: AsyncSequence>(_ source: Source) async throws -> [Int] where Source.Element == Reference {
            try await Array(source).map(\.value)
        }

        private func here<Value>(_ value: Value) -> Value {
            MainActor.preconditionIsolated()
            return value
        }

        @Test
        func `The four operators`() async throws {
            #expect(try await values(source.map { here($0) }) == [1, 1, 2, 3])
            #expect(try await values(source.filter { here($0.value > 1) }) == [2, 3])
            #expect(try await values(source.compactMap { here($0.value > 1 ? $0 : nil) }) == [2, 3])
            #expect(try await values(source.flatMap { here([$0, end].async) }) == [1, 0, 1, 0, 2, 0, 3, 0])
        }

        @Test
        func `Sequences beside, inside and between each other`() async throws {
            #expect(try await values(source.concatenated(with: source)) == [1, 1, 2, 3, 1, 1, 2, 3])
            #expect(try await values(Steps([source, source]).failure { _ in here(.upstream) }.joined()) == [1, 1, 2, 3, 1, 1, 2, 3])
            #expect(try await values(source.interspersed(with: end)) == [1, 0, 1, 0, 2, 0, 3])
            #expect(try await values(source.interspersed(with: Steps([end, end]))) == [1, 0, 0, 1, 0, 0, 2, 0, 0, 3])
        }

        @Test
        func `Elements seen together`() async throws {
            #expect(try await values(source.pairs().map { $1 }) == [1, 2, 3])
            #expect(try await values(source.map { Optional($0) }.compacted()) == [1, 1, 2, 3])
            #expect(try await values(source.failure { here($0) }) == [1, 1, 2, 3])
            #expect(try await values(source.scan(end) { here(Reference($0.value + $1.value)) }) == [1, 2, 4, 7])
            #expect(try await values(source.scan { here(Reference($0.value + $1.value)) }) == [1, 2, 4, 7])
            #expect(try await values(source.distinct.consecutive { here($0.value == $1.value) }) == [1, 2, 3])
            #expect(try await Array(source.chunked(count: 3)).map(\.count) == [3, 1])
            #expect(try await Array(source.chunked { here($0.value == $1.value) }).map(\.count) == [2, 1, 1])
            #expect(try await Array(source.chunked(on: { here($0.value) })).map(\.0) == [1, 2, 3])
        }

        @Test
        func `Collections`() async throws {
            let groups = try await Dictionary(grouping: source) { here($0.value) }
            #expect(groups.mapValues(\.count) == [1: 2, 2: 1, 3: 1])
            let sums = try await Dictionary(source.map { ($0.value, $0) }) { here(Reference($0.value + $1.value)) }
            #expect(sums.mapValues(\.value) == [1: 2, 2: 2, 3: 3])
        }
    }
}
