//
//  SwiftViewCore.swift
//  swift-view-core
//

// SwiftViewCore holds what every SwiftUI-shaped framework shares and what does not
// depend on a renderer: structural identity and the carriers that `@ViewBuilder`
// produces.
//
// It deliberately has no `View` protocol. A framework (SwiftWebUI, SwiftLVGLUI)
// declares its own `View` with its own node type and conforms the carriers to it
// with conditional conformances, so the carriers here constrain nothing.
