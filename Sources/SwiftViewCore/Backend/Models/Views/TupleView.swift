//
//  TupleView.swift
//  swift-view-core
//

// The fixed-arity carriers `@ViewBuilder` produces for a block of 2 to 10 views.
//
// SwiftUI uses one parameter-pack `TupleView<each Content>`. Embedded Swift 6.3 and
// 6.4 cannot compile a protocol requirement called through a pack (M0 spike S4), so
// these stay until Embedded Swift 6.5 ships, after which one pack carrier replaces
// them. They are public only because a public `buildBlock` must return a public type
// (verified in M0); they are not part of the documented API and nobody should name
// them in code.


/// The carrier for a view-builder block of 2 views.
@_documentation(visibility: private)
public struct TupleView2<C0, C1> {
    public let c0: C0
    public let c1: C1

    public init(_ c0: C0, _ c1: C1) {
        self.c0 = c0
        self.c1 = c1
    }
}

/// The carrier for a view-builder block of 3 views.
@_documentation(visibility: private)
public struct TupleView3<C0, C1, C2> {
    public let c0: C0
    public let c1: C1
    public let c2: C2

    public init(_ c0: C0, _ c1: C1, _ c2: C2) {
        self.c0 = c0
        self.c1 = c1
        self.c2 = c2
    }
}

/// The carrier for a view-builder block of 4 views.
@_documentation(visibility: private)
public struct TupleView4<C0, C1, C2, C3> {
    public let c0: C0
    public let c1: C1
    public let c2: C2
    public let c3: C3

    public init(_ c0: C0, _ c1: C1, _ c2: C2, _ c3: C3) {
        self.c0 = c0
        self.c1 = c1
        self.c2 = c2
        self.c3 = c3
    }
}

/// The carrier for a view-builder block of 5 views.
@_documentation(visibility: private)
public struct TupleView5<C0, C1, C2, C3, C4> {
    public let c0: C0
    public let c1: C1
    public let c2: C2
    public let c3: C3
    public let c4: C4

    public init(_ c0: C0, _ c1: C1, _ c2: C2, _ c3: C3, _ c4: C4) {
        self.c0 = c0
        self.c1 = c1
        self.c2 = c2
        self.c3 = c3
        self.c4 = c4
    }
}

/// The carrier for a view-builder block of 6 views.
@_documentation(visibility: private)
public struct TupleView6<C0, C1, C2, C3, C4, C5> {
    public let c0: C0
    public let c1: C1
    public let c2: C2
    public let c3: C3
    public let c4: C4
    public let c5: C5

    public init(_ c0: C0, _ c1: C1, _ c2: C2, _ c3: C3, _ c4: C4, _ c5: C5) {
        self.c0 = c0
        self.c1 = c1
        self.c2 = c2
        self.c3 = c3
        self.c4 = c4
        self.c5 = c5
    }
}

/// The carrier for a view-builder block of 7 views.
@_documentation(visibility: private)
public struct TupleView7<C0, C1, C2, C3, C4, C5, C6> {
    public let c0: C0
    public let c1: C1
    public let c2: C2
    public let c3: C3
    public let c4: C4
    public let c5: C5
    public let c6: C6

    public init(_ c0: C0, _ c1: C1, _ c2: C2, _ c3: C3, _ c4: C4, _ c5: C5, _ c6: C6) {
        self.c0 = c0
        self.c1 = c1
        self.c2 = c2
        self.c3 = c3
        self.c4 = c4
        self.c5 = c5
        self.c6 = c6
    }
}

/// The carrier for a view-builder block of 8 views.
@_documentation(visibility: private)
public struct TupleView8<C0, C1, C2, C3, C4, C5, C6, C7> {
    public let c0: C0
    public let c1: C1
    public let c2: C2
    public let c3: C3
    public let c4: C4
    public let c5: C5
    public let c6: C6
    public let c7: C7

    public init(_ c0: C0, _ c1: C1, _ c2: C2, _ c3: C3, _ c4: C4, _ c5: C5, _ c6: C6, _ c7: C7) {
        self.c0 = c0
        self.c1 = c1
        self.c2 = c2
        self.c3 = c3
        self.c4 = c4
        self.c5 = c5
        self.c6 = c6
        self.c7 = c7
    }
}

/// The carrier for a view-builder block of 9 views.
@_documentation(visibility: private)
public struct TupleView9<C0, C1, C2, C3, C4, C5, C6, C7, C8> {
    public let c0: C0
    public let c1: C1
    public let c2: C2
    public let c3: C3
    public let c4: C4
    public let c5: C5
    public let c6: C6
    public let c7: C7
    public let c8: C8

    public init(_ c0: C0, _ c1: C1, _ c2: C2, _ c3: C3, _ c4: C4, _ c5: C5, _ c6: C6, _ c7: C7, _ c8: C8) {
        self.c0 = c0
        self.c1 = c1
        self.c2 = c2
        self.c3 = c3
        self.c4 = c4
        self.c5 = c5
        self.c6 = c6
        self.c7 = c7
        self.c8 = c8
    }
}

/// The carrier for a view-builder block of 10 views.
@_documentation(visibility: private)
public struct TupleView10<C0, C1, C2, C3, C4, C5, C6, C7, C8, C9> {
    public let c0: C0
    public let c1: C1
    public let c2: C2
    public let c3: C3
    public let c4: C4
    public let c5: C5
    public let c6: C6
    public let c7: C7
    public let c8: C8
    public let c9: C9

    public init(_ c0: C0, _ c1: C1, _ c2: C2, _ c3: C3, _ c4: C4, _ c5: C5, _ c6: C6, _ c7: C7, _ c8: C8, _ c9: C9) {
        self.c0 = c0
        self.c1 = c1
        self.c2 = c2
        self.c3 = c3
        self.c4 = c4
        self.c5 = c5
        self.c6 = c6
        self.c7 = c7
        self.c8 = c8
        self.c9 = c9
    }
}
