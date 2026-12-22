# async-sequence

Use this package when you transform an AsyncSequence with map, filter, compactMap or flatMap and the closures must run in the caller's isolation, for example on the MainActor.

Class: atom.

Licence: AGPL 3.0 only, or the [commercial licence](https://rule.codes/licence), from €1,000 a year.

## Install

- `.package(url: "https://github.com/rule-codes/async-sequence", branch: "main")`
- `.product(name: "Async Sequence", package: "async-sequence")`

## Products

- `Async Sequence` (library)

## Platforms

- macOS 27
- iOS 27
- tvOS 27
- watchOS 27
- visionOS 27

## Interface

### Async_Sequence

- `Async.Sequence` (enum)
- `Async.Sequence.CompactMap` (struct)
- `Async.Sequence.CompactMap.Element` (typealias)
- `Async.Sequence.CompactMap.Iterator` (struct)
- `Async.Sequence.Filter` (struct)
- `Async.Sequence.Filter.Element` (typealias)
- `Async.Sequence.Filter.Iterator` (struct)
- `Async.Sequence.FlatMap` (struct)
- `Async.Sequence.FlatMap.Element` (typealias)
- `Async.Sequence.FlatMap.Iterator` (struct)
- `Async.Sequence.Map` (struct)
- `Async.Sequence.Map.Element` (typealias)
- `Async.Sequence.Map.Iterator` (struct)
