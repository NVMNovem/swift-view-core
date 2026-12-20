//
//  OptionalView.swift
//  swift-view-core
//

/// The carrier `@ViewBuilder` produces for an `if` without `else`.
///
/// Public because a public `buildOptional` must return a public type. It is not meant
/// to be written by hand, so it stays out of the documentation.
@_documentation(visibility: private)
public struct OptionalView<Wrapped> {
    public let content: Wrapped?

    public init(_ content: Wrapped?) {
        self.content = content
    }
}
