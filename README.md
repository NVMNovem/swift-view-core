# swift-view-core

The renderer-neutral core shared by SwiftUI-shaped frameworks from Novem, such as
[SwiftLVGLUI](https://github.com/NVMNovem/swift-lvgl-ui) and, later,
[SwiftWebUI](https://github.com/NVMNovem/swift-web-ui).

`SwiftViewCore` holds what does not depend on a renderer:

- structural identity: `ViewIdentityPath`, `ViewPathComponent`, `ViewIdentityToken`,
  `ViewIdentifiable`;
- the carriers `@ViewBuilder` produces: `TupleView2…10`, `ConditionalView`,
  `OptionalView`, `EmptyView`, and `ForEach`;
- state: `@State` (reference-backed, in slots per view path), `Binding` (a pair of
  closures);
- lifecycle: `ViewLifecycleStore`, which decides when `onAppear`, `onDisappear`, `task`
  and `onChange` run;
- `ViewHost`, the renderer-neutral half of a mounted root: it runs builds under
  `withObservationTracking` and folds every state write and observed change into one
  rebuild request.

It re-exports [SwiftObservation](https://github.com/NVMNovem/swift-observation), so
`@Observable` models work in every framework built on it.

It has no `View` protocol. Each framework declares its own `View` with its own node type
and conforms the carriers to it with conditional conformances, so nothing here knows
about HTML, CSS or LVGL.

The module is Embedded Swift compatible: no Foundation, no existentials, no reflection,
no dynamic casts, no `weak`. It does not use Swift concurrency either: a framework's
`task` modifier hands the lifecycle store a closure that starts the task.

## How a framework uses it

A framework's `View.makeViewNode(in:)` enters the view's path as the state scope while
`body` runs (`StateSlotStorage.beginScope`, `@_spi(Rendering)`). Its runtime owns one
`ViewHost` per mounted root:

```swift
let host = ViewHost(requestRebuild: { /* rebuild at the next refresh, not now */ })
host.install()
var tree = host.build { lower(rootView) }   // tracked: State, @Observable reads
mount(tree); host.commit()                   // onAppear, task, onChange run now
// later, when host.needsRebuild:
let next = host.build { lower(rootView) }
apply(diff(tree, next)); tree = next; host.commit()
```

State, Observation and the stores assume one UI thread. The framework's runtime is
responsible for keeping every write there.

`swift test --traits EmbeddedObservation` runs the tests against SwiftObservation's own
implementation, as Embedded Swift uses it.

## The fixed-arity carriers

SwiftUI uses one parameter-pack `TupleView<each Content>`. Embedded Swift 6.3 and 6.4
cannot call a protocol requirement through a pack, so the carriers have fixed arity
until Embedded Swift 6.5 ships. They are `public` only because a public `buildBlock`
must return a public type, and are hidden from the documentation with
`@_documentation(visibility: private)`. Do not name them in code.
