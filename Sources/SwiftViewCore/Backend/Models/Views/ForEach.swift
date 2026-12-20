//
//  ForEach.swift
//  swift-view-core
//

/// A view that computes its children from a collection.
///
/// The framework that imports SwiftViewCore makes it a view of its own kind and adds
/// the `@ViewBuilder` initializers. With an `id`, every element is matched by that
/// identity across rebuilds, so its state, lifecycle and rendered objects follow it
/// when the collection is reordered. Without one, elements are matched by position.
public struct ForEach<Data: Sequence, Content> {
    public let data: Data
    public let content: (Data.Element) -> Content
    /// The explicit identity of an element, if the caller gave one.
    public let identify: ((Data.Element) -> ViewIdentityToken)?

    @_spi(Rendering)
    public init(
        data: Data,
        identify: ((Data.Element) -> ViewIdentityToken)?,
        content: @escaping (Data.Element) -> Content
    ) {
        self.data = data
        self.identify = identify
        self.content = content
    }
}
