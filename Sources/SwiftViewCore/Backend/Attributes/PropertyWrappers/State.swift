//
//  State.swift
//  swift-view-core
//

/// View-local mutable state.
///
/// Storage is owned by the mounted root's ``StateSlotStore``, not by the view struct. A
/// view struct is made again on every rebuild, so a box held inside it could not
/// survive; keying storage on the view's structural identity lets a rebuilt view at the
/// same position resolve to the same box.
///
/// Binding is lazy. A view is constructed while its *parent's* `body` runs, so at that
/// moment the ambient identity is the parent's. The first read or projection happens
/// while the view's own `body` runs, when its own identity is available. The closures of
/// a ``Binding`` that `body` makes count as part of it, whenever they run, and so do the
/// actions and tasks that a framework runs for the view through ``StateSlotOwner``. Two
/// consequences:
///
/// - A state that none of these reads or projects never binds, and reverts to a box per
///   rebuild. Nothing can tell.
/// - Without an installed store (a view lowered directly in a test), every state has a
///   private box.
///
/// A write asks the mounted root for one rebuild. However many writes happen before it
/// runs, they share it. Read and write state only on the UI task.
@propertyWrapper
public struct State<Value> {
    final class Storage {
        var value: Value
        init(_ value: Value) { self.value = value }
    }

    /// Indirection so a `State` copied into an escaping action closure observes the
    /// same resolved box as the view that created it.
    private final class Cell {
        var storage: Storage?
        let initialValue: Value
        let site: StateDeclarationSite

        init(initialValue: Value, site: StateDeclarationSite) {
            self.initialValue = initialValue
            self.site = site
        }
    }

    private let cell: Cell

    public init(
        wrappedValue: Value,
        file: StaticString = #fileID,
        line: UInt32 = #line,
        column: UInt32 = #column
    ) {
        cell = Cell(
            initialValue: wrappedValue,
            site: StateDeclarationSite(file: file, line: line, column: column)
        )
    }

    /// As SwiftUI has it, for an `init` that sets the state itself: `_count = State(initialValue: 3)`.
    public init(
        initialValue: Value,
        file: StaticString = #fileID,
        line: UInt32 = #line,
        column: UInt32 = #column
    ) {
        self.init(wrappedValue: initialValue, file: file, line: line, column: column)
    }

    private var storage: Storage {
        if let storage = cell.storage { return storage }

        guard let (store, path) = StateSlotStorage.binding else {
            let storage = Storage(cell.initialValue)
            cell.storage = storage
            return storage
        }

        let key = StateSlotKey(path: path, site: cell.site)
        if let storage = store.slot(for: key)?.object(Storage.self, holding: Value.self) {
            cell.storage = storage
            return storage
        }

        let storage = Storage(cell.initialValue)
        store.setSlot(RetainedBox(storage, holding: Value.self), for: key)
        cell.storage = storage
        return storage
    }

    public var wrappedValue: Value {
        get { storage.value }
        nonmutating set {
            storage.value = newValue
            ViewInvalidation.invalidate()
        }
    }

    /// A binding that reads and writes this state.
    public var projectedValue: Binding<Value> {
        let storage = storage
        return Binding(
            resolvedGet: { storage.value },
            set: {
                storage.value = $0
                ViewInvalidation.invalidate()
            }
        )
    }
}

/// The hook a state write calls to ask the mounted root for a rebuild.
///
/// One callback, installed by the root's ``ViewHost``: a write invalidates the whole
/// root rather than a dependency subgraph.
@_spi(Rendering)
public enum ViewInvalidation {
    nonisolated(unsafe) private static var callback: (() -> Void)?

    public static func install(_ callback: @escaping () -> Void) {
        self.callback = callback
    }

    public static func clear() {
        callback = nil
    }

    /// Asks for a rebuild, if a root is mounted.
    public static func invalidate() {
        callback?()
    }
}
