import Testing

extension Task where Failure == Never {
    func value(while deaf: [Driven<Int>.Control]) async -> Success {
        let success = await withTaskCancellationHandler {
            await value
        } onCancel: {
            for control in deaf { control.give(.end) }
        }
        #expect(deaf.allSatisfy { $0.running == 1 }, "the reader returned only after a source that ignores its cancellation")
        for control in deaf { control.give(.end) }
        for control in deaf { await control.stopped() }
        return success
    }
}
