//
//  StateSlotStore.swift
//  swift-view-core
//

/// Owns `@State` boxes across rebuilds, keyed by structural view identity.
///
/// A view struct is made again on every rebuild, so a box stored in the struct cannot
/// survive. The store moves ownership out of the view and into the mounted root, so a
/// rebuilt view at the same structural path resolves to the same box.
///
/// A mounted root owns one store, through its ``ViewHost``. When none is installed (a
/// view lowered directly in a test), `State` falls back to a private box.
public final class StateSlotStore {
    private var slots: [StateSlotKey: RetainedBox] = [:]
    /// The view paths of the build that runs, or of the last one.
    private var visitedPaths: Set<ViewIdentityPath> = []
    private var isBuilding = false
    let weakSelf = WeakReference<StateSlotStore>()

    public init() {
        weakSelf.object = self
    }

    deinit {
        weakSelf.object = nil
        releaseAll()
    }

    // MARK: Build lifecycle

    /// Starts recording which view paths this build reaches.
    public func beginBuild() {
        visitedPaths = []
        isBuilding = true
    }

    /// Releases every slot whose view this build did not reach.
    ///
    /// Liveness is judged by view path, not by whether a slot was read: a view that
    /// renders without reading one of its states (`if expanded { Text(detail) }`) must
    /// keep it.
    public func endBuild() {
        guard isBuilding else { return }
        isBuilding = false
        var survivors: [StateSlotKey: RetainedBox] = [:]
        survivors.reserveCapacity(slots.count)
        for (key, slot) in slots {
            if visitedPaths.contains(key.path) {
                survivors[key] = slot
            } else {
                slot.releaseObject()
            }
        }
        slots = survivors
    }

    /// Whether the view at `path` exists, so that a state of it may get a slot now.
    func isAlive(_ path: ViewIdentityPath) -> Bool {
        isBuilding || visitedPaths.contains(path)
    }

    func markVisited(_ path: ViewIdentityPath) {
        guard isBuilding else { return }
        visitedPaths.insert(path)
    }

    // MARK: Slot access

    func slot(for key: StateSlotKey) -> RetainedBox? {
        slots[key]
    }

    func setSlot(_ slot: RetainedBox, for key: StateSlotKey) {
        slots[key]?.releaseObject()
        slots[key] = slot
    }

    /// Releases every slot. Called when a root unmounts.
    public func releaseAll() {
        for slot in slots.values {
            slot.releaseObject()
        }
        slots = [:]
        visitedPaths = []
        isBuilding = false
    }

    /// The number of live slots, for tests and diagnostics.
    public var slotCount: Int { slots.count }
}

/// The installed store and the view scope currently being evaluated.
///
/// One mounted root installs its store. The scope is the path of the view whose `body`
/// is running, which is what makes lazy binding resolve to the owning view rather than
/// to its parent. Everything here runs on the UI task.
@_spi(Rendering)
public enum StateSlotStorage {
    nonisolated(unsafe) private static var store: StateSlotStore?
    nonisolated(unsafe) private static var scope: ViewIdentityPath?

    public static func install(_ store: StateSlotStore) {
        self.store = store
    }

    public static func clear() {
        store = nil
        scope = nil
    }

    static var activeStore: StateSlotStore? { store }
    static var activeScope: ViewIdentityPath? { scope }

    /// The view that is being evaluated, with the store that is installed now.
    ///
    /// A framework asks for it where a view's `body` hands it something to run later: the
    /// action of a button, of `onAppear`, of a task. See ``StateSlotOwner``.
    public static var currentOwner: StateSlotOwner? {
        guard let store, let scope else { return nil }
        return StateSlotOwner(store: store.weakSelf, path: scope)
    }

    /// The store and the view a state binds to that is read now for the first time: those
    /// of the `body` that is running, or else of the action or the task that is.
    static var binding: (store: StateSlotStore, path: ViewIdentityPath)? {
        if let store, let scope { return (store, scope) }
        #if !hasFeature(Embedded)
        if let owner = StateSlotOwner.ofTask, let store = owner.store.object, store.isAlive(owner.path) {
            return (store, owner.path)
        }
        #endif
        return nil
    }

    /// Runs `body` with another store and scope, and puts back what was there. `nil` keeps
    /// the store.
    static func with<Result>(
        _ store: StateSlotStore?, _ scope: ViewIdentityPath?, _ body: () -> Result
    ) -> Result {
        let previous = (store: self.store, scope: self.scope)
        let entered = store ?? self.store
        self.store = entered
        self.scope = scope
        defer {
            // Unless `body` mounted or unmounted a root.
            if self.store === entered {
                self.store = previous.store
                self.scope = previous.scope
            }
        }
        return body()
    }

    /// Records that a build reached the view at `path`.
    public static func markVisited(_ path: ViewIdentityPath) {
        store?.markVisited(path)
    }

    /// Enters `path` as the current scope and returns the scope to restore afterwards.
    ///
    /// `nil` suppresses binding, which keeps a detached traversal out of the store.
    public static func beginScope(_ path: ViewIdentityPath?) -> ViewIdentityPath? {
        let previous = scope
        scope = path
        return previous
    }

    public static func endScope(_ previous: ViewIdentityPath?) {
        scope = previous
    }
}

/// The view whose `body` made something that runs later: the closures of a ``Binding``,
/// or an action that a framework keeps. A `@State` these read for the first time belongs
/// to that view.
///
/// Without it, a state that `body` itself does not read in a build would have no slot in
/// that build, and an action would write to a value that nothing ever sees: a counter
/// that is only shown under an `if`, and raised in an `onAppear`.
///
/// A framework takes ``StateSlotStorage/currentOwner`` where the view declares the action,
/// which is while its `body` runs, and runs the action with ``run(_:)``, or an
/// asynchronous one with ``runTask(_:)``.
@_spi(Rendering)
public struct StateSlotOwner: @unchecked Sendable {
    /// Not retained: a state may hold a binding, and the store holds the state.
    let store: WeakReference<StateSlotStore>
    let path: ViewIdentityPath

    /// Runs `body` as if it were part of the view's `body`.
    ///
    /// Once the view is gone, a state that never had a slot gets a private box. A slot
    /// would hand its value to the next view that appears in the same place.
    public func run<Result>(_ body: () -> Result) -> Result {
        guard let store = store.object, store.isAlive(path) else {
            return StateSlotStorage.with(nil, nil, body)
        }
        return StateSlotStorage.with(store, path, body)
    }

    #if !hasFeature(Embedded)
    /// The owner of the task that runs now, if a framework started it with ``runTask(_:)``
    /// or it was made inside ``runAction(_:)``.
    @TaskLocal static var ofTask: StateSlotOwner?

    /// Runs an action of the view, as ``run(_:)`` does, and lets a `Task` the action makes
    /// find the view's states too.
    public func runAction<Result>(_ body: () -> Result) -> Result {
        Self.$ofTask.withValue(self) { run(body) }
    }

    /// Runs a task of the view. Between two `await`s no `body` runs, so the view is
    /// remembered with the task and not as the scope.
    nonisolated(nonsending) public func runTask<Result>(
        _ body: nonisolated(nonsending) () async -> Result
    ) async -> Result {
        await Self.$ofTask.withValue(self, operation: body)
    }
    #else
    public func runAction<Result>(_ body: () -> Result) -> Result {
        run(body)
    }
    #endif
}
