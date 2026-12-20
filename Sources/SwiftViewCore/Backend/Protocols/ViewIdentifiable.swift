//
//  ViewIdentifiable.swift
//  swift-view-core
//

/// A value that can serve as the explicit identity of a `ForEach` element.
///
/// Embedded Swift cannot store `AnyHashable`, so identities reduce to a concrete
/// ``ViewIdentityToken``. Identity always comes from the caller, never from content.
public protocol ViewIdentifiable {
    var viewIdentityToken: ViewIdentityToken { get }
}

extension Int: ViewIdentifiable {
    public var viewIdentityToken: ViewIdentityToken { .int(self) }
}

extension String: ViewIdentifiable {
    public var viewIdentityToken: ViewIdentityToken { .string(self) }
}

public extension ViewIdentifiable where Self: RawRepresentable, RawValue == Int {
    var viewIdentityToken: ViewIdentityToken { .int(rawValue) }
}

public extension ViewIdentifiable where Self: RawRepresentable, RawValue == String {
    var viewIdentityToken: ViewIdentityToken { .string(rawValue) }
}
