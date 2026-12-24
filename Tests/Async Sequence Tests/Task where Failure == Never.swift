import Testing

extension Task where Failure == Never {
    func value(while deaf: [Driven<Int>.Control]) async -> Success {
        let release = Task<Void, any Swift.Error> {
            try await Task<Never, Never>.sleep(for: .seconds(15))
            for control in deaf { control.give(.end) }
        }
        let success = await value
        release.cancel()
        #expect(deaf.allSatisfy { $0.running == 1 }, "the reader returned only after a source that ignores its cancellation")
        for control in deaf { control.give(.end) }
        for control in deaf { await control.stopped() }
        return success
    }
}
