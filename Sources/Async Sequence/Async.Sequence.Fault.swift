#if !hasFeature(Embedded)

    extension Async.Sequence {
        struct Fault<Failure: Swift.Error>: Sendable {
            let error: Failure
            let isOwn: Bool
        }
    }

    extension Async.Sequence.Fault {
        static func first(
            of sources: [@Sendable () async -> Self?]
        ) async -> Self? {
            await withTaskGroup(of: Self?.self) { group in
                for source in sources { group.addTask { await source() } }
                var first: Self?
                for await case .some(let fault) in group {
                    group.cancelAll()
                    first = fault.preferred(over: first)
                }
                return first
            }
        }

        func preferred(over earlier: Self?) -> Self {
            guard let earlier, earlier.isOwn || !isOwn else { return self }
            return earlier
        }
    }

#endif
