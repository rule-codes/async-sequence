#if !hasFeature(Embedded)

    import _Concurrency

    extension Async.Sequence.Outlet {
        struct Works {
            var first: InlineArray<3, Task<Void, Never>?> = InlineArray(repeating: nil)
            var others: [Task<Void, Never>] = []
        }
    }

    extension Async.Sequence.Outlet.Works {
        mutating func append(_ work: Task<Void, Never>) {
            for index in first.indices where first[index] == nil {
                first[index] = work
                return
            }
            others.append(work)
        }

        func cancel() {
            for index in first.indices { first[index]?.cancel() }
            for work in others { work.cancel() }
        }
    }

#endif
