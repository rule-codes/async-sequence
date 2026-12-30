# async-sequence

Use this package when you transform an AsyncSequence with map, filter, compactMap or flatMap and the closures must run in the caller's isolation, for example on the MainActor. It also gives `Async.Sequence.Witness`, one type for any async sequence that keeps the type of its failure, made from a closure that gives a fresh iterator or from another AsyncSequence.

Class: atom.

Licence: AGPL 3.0 only, or the [commercial licence](https://rule.codes/licence), from €2,000 a year.

## Install

- `.package(url: "https://github.com/rule-codes/async-sequence", branch: "main")`
- `.product(name: "Async Sequence", package: "async-sequence")`
- `.product(name: "Async Sequence Clock", package: "async-sequence")`, which needs `traits: ["Clock"]` on the `.package` line
- `.product(name: "Async Sequence Operators", package: "async-sequence")`

Module `Async` here has the same name as the one of vapor/core; to use both, write:

`.product(name: "Async", package: "core", moduleAliases: ["Async": "VaporAsync"])`

Module `Either` here has the same name as the one of pointfreeco/swift-prelude; to use both, write:

`.product(name: "Either", package: "swift-prelude", moduleAliases: ["Either": "PointFreeEither"])`

Module `Storage` here has the same name as the one of supabase/supabase-swift; to use both, write:

`.product(name: "Storage", package: "supabase-swift", moduleAliases: ["Storage": "SupabaseStorage"])`

Module `Tagged` here has the same name as the one of pointfreeco/swift-tagged; to use both, write:

`.product(name: "Tagged", package: "swift-tagged", moduleAliases: ["Tagged": "PointFreeTagged"])`

## Products

- `Async Sequence` (library)
- `Async Sequence Clock` (library)
- `Async Sequence Operators` (library)

## Traits

- `Clock`

## Platforms

- macOS 27
- iOS 27
- tvOS 27
- watchOS 27
- visionOS 27

## Interface

### Async_Sequence

- `Async.Sequence` (enum)
- `Async.Sequence.Bound` (enum)
- `Async.Sequence.Buffer` (struct)
- `Async.Sequence.Buffer.Element` (typealias)
- `Async.Sequence.Buffer.Iterator` (struct)
- `Async.Sequence.Chunk` (struct)
- `Async.Sequence.Chunk.Element` (typealias)
- `Async.Sequence.Chunk.Iterator` (struct)
- `Async.Sequence.Combine` (struct)
- `Async.Sequence.Combine.Element` (typealias)
- `Async.Sequence.Combine.Iterator` (struct)
- `Async.Sequence.Compact` (struct)
- `Async.Sequence.Compact.Element` (typealias)
- `Async.Sequence.Compact.Iterator` (struct)
- `Async.Sequence.Concatenation` (struct)
- `Async.Sequence.Concatenation.Element` (typealias)
- `Async.Sequence.Concatenation.Iterator` (struct)
- `Async.Sequence.Distinct` (struct)
- `Async.Sequence.Distinct.Consecutive` (struct)
- `Async.Sequence.Distinct.Consecutive.Element` (typealias)
- `Async.Sequence.Distinct.Consecutive.Iterator` (struct)
- `Async.Sequence.Elements` (struct)
- `Async.Sequence.Elements.Element` (typealias)
- `Async.Sequence.Elements.Iterator` (struct)
- `Async.Sequence.Failing` (struct)
- `Async.Sequence.Failing.Element` (typealias)
- `Async.Sequence.Failing.Iterator` (struct)
- `Async.Sequence.Filter` (struct)
- `Async.Sequence.Filter.Element` (typealias)
- `Async.Sequence.Filter.Iterator` (struct)
- `Async.Sequence.Gather` (struct)
- `Async.Sequence.Gather.Element` (typealias)
- `Async.Sequence.Gather.Iterator` (struct)
- `Async.Sequence.Interspersion` (struct)
- `Async.Sequence.Interspersion.Element` (typealias)
- `Async.Sequence.Interspersion.Iterator` (struct)
- `Async.Sequence.Join` (struct)
- `Async.Sequence.Join.Element` (typealias)
- `Async.Sequence.Join.Iterator` (struct)
- `Async.Sequence.Latest` (struct)
- `Async.Sequence.Latest.Element` (typealias)
- `Async.Sequence.Latest.Iterator` (struct)
- `Async.Sequence.Map` (struct)
- `Async.Sequence.Map.Element` (typealias)
- `Async.Sequence.Map.Iterator` (struct)
- `Async.Sequence.Merge` (struct)
- `Async.Sequence.Merge.Iterator` (struct)
- `Async.Sequence.Once` (struct)
- `Async.Sequence.Once.Iterator` (struct)
- `Async.Sequence.Pairs` (struct)
- `Async.Sequence.Pairs.Element` (typealias)
- `Async.Sequence.Pairs.Iterator` (struct)
- `Async.Sequence.Scan` (struct)
- `Async.Sequence.Scan.Element` (typealias)
- `Async.Sequence.Scan.Iterator` (struct)
- `Async.Sequence.Sealed` (struct)
- `Async.Sequence.Sealed.Element` (typealias)
- `Async.Sequence.Sealed.Failure` (typealias)
- `Async.Sequence.Shared` (struct)
- `Async.Sequence.Shared.Element` (typealias)
- `Async.Sequence.Shared.Iterator` (struct)
- `Async.Sequence.Source` (struct)
- `Async.Sequence.Source.Element` (typealias)
- `Async.Sequence.Start` (enum)
- `Async.Sequence.Switch` (struct)
- `Async.Sequence.Switch.Element` (typealias)
- `Async.Sequence.Switch.Iterator` (struct)
- `Async.Sequence.Transducer` (struct)
- `Async.Sequence.Transduction` (struct)
- `Async.Sequence.Transduction.Element` (typealias)
- `Async.Sequence.Transduction.Iterator` (struct)
- `Async.Sequence.Witness` (struct)
- `Async.Sequence.Witness.Iterator` (struct)
- `Async.Sequence.Zip` (struct)
- `Async.Sequence.Zip.Element` (typealias)
- `Async.Sequence.Zip.Iterator` (struct)

### Async_Sequence_Clock

- `Async.Sequence.Interval` (struct)
- `Async.Sequence.Interval.Element` (typealias)
- `Async.Sequence.Interval.Iterator` (struct)
- `Async.Sequence.Kept` (enum)
- `Async.Sequence.Missed` (enum)

## Left out

- Waiting for a source that ignores its cancellation. An operator that runs its sources in tasks (merge, zip, combine, latest, sample, switch, debounce, throttle, chunks by signal or time, buffer, shared) returns at once when its reader is cancelled, when one source fails, and when the end of one source ends the whole. A cancelled reader gets `nil`, never an error. The sources still running are cancelled and not awaited, so a source may still be stopping when the reader has returned. A source that ignores its cancellation keeps its own task, and the sequences the operator was made from, until it returns by itself; what it gives or throws after that is dropped.
