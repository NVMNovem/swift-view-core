//
//  Binding.swift
//  swift-view-core
//

/// A two-way connection to a value that something else owns.
///
/// A binding is a pair of closures. `$state` makes one that reads and writes a
/// ``State``; ``init(get:set:)`` makes one over anything else. `$contact.name` makes one
/// to a property of the value, and ``Bindable`` does so for an `@Observable` object.
/// Embedded Swift has no key paths, so there that member lookup is not available: write
/// `Binding(get: { model.property }, set: { model.property = $0 })` instead.
///
/// The closures may use a `@State` of the view whose `body` makes the binding, also when
/// nothing else in that `body` does. They run later, often while another view is being
/// evaluated or none is, so the binding remembers whose they are.
#if !hasFeature(Embedded)
@dynamicMemberLookup
#endif
@propertyWrapper
public struct Binding<Value> {
    private let getter: () -> Value
    private let setter: (Value) -> Void
    /// The view whose `body` made this binding.
    private let owner: StateSlotOwner?

    public init(get: @escaping () -> Value, set: @escaping (Value) -> Void) {
        self.init(get: get, set: set, owner: StateSlotStorage.currentOwner)
    }

    /// For closures that read no `@State` that may still have to find its view.
    init(resolvedGet get: @escaping () -> Value, set: @escaping (Value) -> Void) {
        self.init(get: get, set: set, owner: nil)
    }

    fileprivate init(get: @escaping () -> Value, set: @escaping (Value) -> Void, owner: StateSlotOwner?) {
        getter = get
        setter = set
        self.owner = owner
    }

    /// Makes `@Binding var value: Value` in a view's properties work, as in SwiftUI.
    public init(projectedValue: Binding<Value>) {
        self = projectedValue
    }

    /// A binding to a value that never changes; writes are ignored.
    public static func constant(_ value: Value) -> Binding<Value> {
        Binding(resolvedGet: { value }, set: { _ in })
    }

    public var wrappedValue: Value {
        get {
            if let owner { return owner.run(getter) }
            return getter()
        }
        nonmutating set {
            if let owner { owner.run { setter(newValue) } } else { setter(newValue) }
        }
    }

    public var projectedValue: Binding<Value> {
        self
    }
}

#if !hasFeature(Embedded)
extension Binding {
    /// A binding to a property of the value: `$contact.name`.
    public subscript<Subject>(dynamicMember keyPath: WritableKeyPath<Value, Subject>) -> Binding<Subject> {
        let getter = getter
        let setter = setter
        return Binding<Subject>(
            get: { getter()[keyPath: keyPath] },
            set: { new in
                var value = getter()
                value[keyPath: keyPath] = new
                setter(value)
            },
            owner: owner
        )
    }
}
#endif
