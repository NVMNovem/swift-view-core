//
//  Binding.swift
//  swift-view-core
//

/// A two-way connection to a value that something else owns.
///
/// A binding is a pair of closures. `$state` makes one that reads and writes a
/// ``State``; ``init(get:set:)`` makes one over anything else. Embedded Swift has no
/// key paths, so SwiftUI's `$model.property` member lookup is not available: write
/// `Binding(get: { model.property }, set: { model.property = $0 })` instead.
@propertyWrapper
public struct Binding<Value> {
    private let getter: () -> Value
    private let setter: (Value) -> Void

    public init(get: @escaping () -> Value, set: @escaping (Value) -> Void) {
        getter = get
        setter = set
    }

    /// Makes `@Binding var value: Value` in a view's properties work, as in SwiftUI.
    public init(projectedValue: Binding<Value>) {
        self = projectedValue
    }

    /// A binding to a value that never changes; writes are ignored.
    public static func constant(_ value: Value) -> Binding<Value> {
        Binding(get: { value }, set: { _ in })
    }

    public var wrappedValue: Value {
        get { getter() }
        nonmutating set { setter(newValue) }
    }

    public var projectedValue: Binding<Value> {
        self
    }
}
