//
//  SwiftViewCore.swift
//  swift-view-core
//

// SwiftViewCore holds what every SwiftUI-shaped framework shares and what does not
// depend on a renderer: structural identity, the carriers that `@ViewBuilder`
// produces, `State` and `Binding`, the lifecycle store, and `ViewHost`, which runs
// builds under observation tracking and folds invalidations into one rebuild.
//
// It deliberately has no `View` protocol. A framework (SwiftWebUI, SwiftLVGLUI)
// declares its own `View` with its own node type and conforms the carriers to it
// with conditional conformances, so the carriers here constrain nothing.

// `@Observable` models work in every framework built on this core.
@_exported import SwiftObservation
