# swift-view-core

The renderer-neutral core shared by SwiftUI-shaped frameworks from Novem, such as
[SwiftLVGLUI](https://github.com/NVMNovem/swift-lvgl-ui) and, later,
[SwiftWebUI](https://github.com/NVMNovem/swift-web-ui).

`SwiftViewCore` holds what does not depend on a renderer:

- structural identity: `ViewIdentityPath`, `ViewPathComponent`, `ViewIdentityToken`;
- the carriers `@ViewBuilder` produces: `TupleView2…10`, `ConditionalView`,
  `OptionalView`, `EmptyView`.

It has no `View` protocol. Each framework declares its own `View` with its own node type
and conforms the carriers to it with conditional conformances, so nothing here knows
about HTML, CSS or LVGL.

The module is Embedded Swift compatible: no Foundation, no existentials, no reflection.

## The fixed-arity carriers

SwiftUI uses one parameter-pack `TupleView<each Content>`. Embedded Swift 6.3 and 6.4
cannot call a protocol requirement through a pack, so the carriers have fixed arity
until Embedded Swift 6.5 ships. They are `public` only because a public `buildBlock`
must return a public type, and are hidden from the documentation with
`@_documentation(visibility: private)`. Do not name them in code.
