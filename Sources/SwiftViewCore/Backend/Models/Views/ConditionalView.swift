//
//  ConditionalView.swift
//  swift-view-core
//

/// The branch an `if`/`else` in a view builder took.
@_documentation(visibility: private)
public enum ConditionalStorage<TrueContent, FalseContent> {
    case trueContent(TrueContent)
    case falseContent(FalseContent)
}

/// The carrier `@ViewBuilder` produces for `if`/`else` and `switch`.
///
/// Public because a public `buildEither` must return a public type. It is not meant to
/// be written by hand, so it stays out of the documentation.
@_documentation(visibility: private)
public struct ConditionalView<TrueContent, FalseContent> {
    public let storage: ConditionalStorage<TrueContent, FalseContent>

    public init(storage: ConditionalStorage<TrueContent, FalseContent>) {
        self.storage = storage
    }
}
