//
//  StateSlot.swift
//  swift-view-core
//

/// The source location of one `@State` declaration.
///
/// `State.init` captures it through default arguments, so it describes the property
/// declaration rather than the initializer. Two declarations never share a location and
/// one declaration always reports the same one, which makes it a stable key component
/// without a traversal counter.
///
/// The file is reduced to the address of its `#fileID` literal. Literal addresses are
/// stable for the lifetime of the process, which is all a slot key needs, and that
/// avoids string comparison in Embedded Swift.
public struct StateDeclarationSite: Hashable, Sendable {
    let fileToken: UInt
    let line: UInt32
    let column: UInt32

    init(file: StaticString, line: UInt32, column: UInt32) {
        self.fileToken = UInt(bitPattern: file.utf8Start)
        self.line = line
        self.column = column
    }
}

/// Identity of one state slot: which view, and which declaration inside it.
public struct StateSlotKey: Hashable, Sendable {
    let path: ViewIdentityPath
    let site: StateDeclarationSite
}

/// A retained box, held type-erased as an opaque pointer.
///
/// The core may not use dynamic casts, so the box is recovered with
/// `Unmanaged.fromOpaque`, a static reinterpretation rather than a runtime cast. That
/// is sound because a key implies the declaration and a declaration implies the value
/// type. `valueSize` and `valueAlignment` guard the one case that could break that: a
/// generic view instantiated at two value types reaching the same path. A mismatch
/// discards the slot.
struct RetainedBox {
    let pointer: UnsafeMutableRawPointer
    let release: (UnsafeMutableRawPointer) -> Void
    let valueSize: Int
    let valueAlignment: Int

    /// Retains `object` until ``release()``.
    init<Object: AnyObject, Value>(_ object: Object, holding _: Value.Type) {
        pointer = Unmanaged.passRetained(object).toOpaque()
        release = { Unmanaged<Object>.fromOpaque($0).release() }
        valueSize = MemoryLayout<Value>.size
        valueAlignment = MemoryLayout<Value>.alignment
    }

    /// The object, if the box was made for a `Value` of this layout.
    func object<Object: AnyObject, Value>(_: Object.Type, holding _: Value.Type) -> Object? {
        guard valueSize == MemoryLayout<Value>.size,
              valueAlignment == MemoryLayout<Value>.alignment
        else { return nil }
        return Unmanaged<Object>.fromOpaque(pointer).takeUnretainedValue()
    }

    func releaseObject() {
        release(pointer)
    }
}
