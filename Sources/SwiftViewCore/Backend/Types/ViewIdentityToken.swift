//
//  ViewIdentityToken.swift
//  swift-view-core
//

/// An explicit identity a keyed collection element is matched by.
public enum ViewIdentityToken: Hashable, Sendable {
    case int(Int)
    case string(String)
}
