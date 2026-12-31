//
//  Bindable.swift
//  swift-view-core
//

// Embedded Swift has no key paths. There, write
// `Binding(get: { model.property }, set: { model.property = $0 })`.
#if !hasFeature(Embedded)
/// Makes bindings to the properties of an `@Observable` object: `$basket.note`.
///
/// ```swift
/// struct Checkout: View {
///     @Bindable var basket: Basket
///
///     var body: some View { TextField("Note", text: $basket.note) }
/// }
/// ```
///
/// For an object that a view does not own as a property, such as one from the
/// environment, make one in the `body`: `@Bindable var basket = basket`. Or write
/// `Bindable(basket).note`.
@dynamicMemberLookup
@propertyWrapper
public struct Bindable<Value> {
    public var wrappedValue: Value

    public var projectedValue: Bindable<Value> { self }

    public init(wrappedValue: Value) where Value: AnyObject & Observable {
        self.wrappedValue = wrappedValue
    }

    public init(_ wrappedValue: Value) where Value: AnyObject & Observable {
        self.wrappedValue = wrappedValue
    }

    public init(projectedValue: Bindable<Value>) where Value: AnyObject & Observable {
        self = projectedValue
    }

    /// A binding to a property of the object.
    public subscript<Subject>(
        dynamicMember keyPath: ReferenceWritableKeyPath<Value, Subject>
    ) -> Binding<Subject> where Value: AnyObject {
        let object = wrappedValue
        // The object is no `@State`, so there is no view to find again.
        return Binding(resolvedGet: { object[keyPath: keyPath] }, set: { object[keyPath: keyPath] = $0 })
    }
}
#endif
