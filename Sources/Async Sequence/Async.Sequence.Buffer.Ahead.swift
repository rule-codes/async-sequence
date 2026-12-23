#if !hasFeature(Embedded)

    import Async_Channel
    import Cardinal
    import Ownership
    import _Concurrency

    extension Async.Sequence.Buffer {
        // swift-linter:disable:next domain nesting depth
        // REASON: the task that reads ahead depends on the element and failure types of the buffer it is nested in.
        final class Ahead: Sendable {
            let receiver: Async.Channel<Base.Element, Base.Failure>.Receiver.Shared

            let task: Task<Void, Never>

            init(base: Base, bound: Async.Sequence.Bound) {
                let ends: Async.Channel<Base.Element, Base.Failure>.Ends =
                    switch bound {
                    case .waiting(let count), .oldest(let count), .newest(let count): Async.Channel.ends(capacity: Swift::max(.one, count))
                    case .unbounded: Async.Channel.unbounded()
                    }
                let receiver = ends.receiver.share()
                let slot = Ownership.Slot(ends.sender)
                self.receiver = receiver
                self.task = Task {
                    guard let sender = slot.take() else { return }
                    do throws(Base.Failure) {
                        for try await element in base {
                            guard await Self.send(element, to: sender, dropping: receiver, bound: bound) else { break }
                        }
                    } catch {
                        sender.fail(error)
                        return
                    }
                    sender.finish()
                }
            }

            deinit { task.cancel() }
        }
    }

    extension Async.Sequence.Buffer.Ahead {
        static func send(
            _ element: Base.Element,
            to sender: borrowing Async.Channel<Base.Element, Base.Failure>.Sender,
            dropping receiver: Async.Channel<Base.Element, Base.Failure>.Receiver.Shared,
            bound: Async.Sequence.Bound
        ) async -> Bool {
            switch bound {
            case .waiting:
                guard case .sent = await sender.send(element) else { return false }

            case .oldest, .unbounded:
                _ = sender.offer(element)

            case .newest:
                while case .refused(_, .full) = sender.offer(element) { _ = receiver.poll() }
            }
            return !Task.isCancelled
        }
    }

#endif
