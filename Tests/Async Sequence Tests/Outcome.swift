struct Outcome<Element, Failure: Swift.Error> {
    var values: [Element] = []
    var failures: [Failure] = []
    var late = 0

    init<Source: AsyncSequence>(
        _ source: Source,
        cancellingAfter limit: Int? = nil
    ) async where Source.Element == Element, Source.Failure == Failure {
        await self.init(reading: source.makeAsyncIterator(), cancellingAfter: limit)
    }

    init<Source: AsyncIteratorProtocol>(
        reading source: Source,
        cancellingAfter limit: Int? = nil
    ) async where Source.Element == Element, Source.Failure == Failure {
        var iterator = source
        var ended = false
        while !ended {
            if values.count == limit { unsafe withUnsafeCurrentTask { task in unsafe task?.cancel() } }
            do throws(Failure) {
                if let value = try await iterator.next(isolation: #isolation) {
                    values.append(value)
                } else {
                    ended = true
                }
            } catch {
                failures.append(error)
                ended = true
            }
        }
        for _ in 0..<3 {
            do throws(Failure) {
                if try await iterator.next(isolation: #isolation) != nil { late += 1 }
            } catch {
                late += 1
            }
        }
    }
}

extension Outcome: Sendable where Element: Sendable {}
