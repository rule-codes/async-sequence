struct Steps<Element>: AsyncSequence {
    enum Fault: Swift.Error, Equatable {
        case upstream
        case cancelled
    }

    enum Step {
        case value(Element)
        case failure
    }

    let steps: [Step]
    let endless: Element?

    init(_ values: [Element], failing position: Int? = nil, endless: Element? = nil) {
        var steps = values.map(Step.value)
        if let position { steps.insert(.failure, at: position) }
        self.steps = steps
        self.endless = endless
    }

    struct Iterator: AsyncIteratorProtocol {
        var steps: IndexingIterator<[Step]>
        let endless: Element?
    }
}

extension Steps.Iterator {
    mutating func next(
        isolation actor: isolated (any Actor)? = #isolation
    ) async throws(Steps<Element>.Fault) -> Element? {
        if Task.isCancelled { throw .cancelled }
        switch steps.next() {
        case .some(.value(let value)): return value
        case .some(.failure): throw .upstream
        case nil: return endless
        }
    }
}

extension Steps {
    func makeAsyncIterator() -> Iterator {
        Iterator(steps: steps.makeIterator(), endless: endless)
    }
}

extension Steps: Swift.Sendable where Element: Swift.Sendable {}
extension Steps.Step: Swift.Sendable where Element: Swift.Sendable {}
