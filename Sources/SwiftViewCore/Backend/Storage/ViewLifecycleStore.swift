//
//  ViewLifecycleStore.swift
//  swift-view-core
//

/// Owns what `onAppear`, `onDisappear`, `task` and `onChange` remember between builds,
/// keyed by structural view identity.
///
/// It works like ``StateSlotStore``. Each build registers the lifecycle modifiers it
/// reaches, by path. A path reached for the first time has appeared; a path a build no
/// longer reaches has disappeared. What that means (an action to call, a task to start
/// or cancel) is queued during the build and run by ``commit()``, which the mounted
/// root calls once the screen shows that build. An action therefore never runs inside
/// a `body`, and a task never starts before its view is on screen.
///
/// The store knows nothing about Swift concurrency: a framework's `task` modifier
/// passes a closure that starts the task and returns how to cancel it. That keeps the
/// core building for targets without `_Concurrency`.
///
/// A mounted root owns one store, through its ``ViewHost``. With none installed the
/// modifiers register nothing and nothing runs.
public final class ViewLifecycleStore {
    private var entries: [ViewIdentityPath: Entry] = [:]
    private var visitedPaths: Set<ViewIdentityPath> = []
    private var isBuilding = false
    /// Work for paths that disappeared, run before ``effects``.
    private var removals: [() -> Void] = []
    /// Work for this build's own registrations, in tree order.
    private var effects: [() -> Void] = []

    public init() {}

    /// What one lifecycle modifier remembers between builds.
    final class Entry {
        /// The latest disappear action, so it sees the values of the newest build.
        var disappear: (() -> Void)?
        /// Cancels the running task, if there is one.
        var cancel: (() -> Void)?
        /// The task's `id` or the observed `onChange` value.
        var value: RetainedBox?

        deinit {
            value?.releaseObject()
        }

        func value<Value>(as _: Value.Type) -> Value? {
            value?.object(Box<Value>.self, holding: Value.self)?.value
        }

        func setValue<Value>(_ newValue: Value) {
            value?.releaseObject()
            value = RetainedBox(Box(newValue), holding: Value.self)
        }
    }

    final class Box<Value> {
        let value: Value
        init(_ value: Value) { self.value = value }
    }

    // MARK: Build lifecycle

    /// Starts recording which lifecycle modifiers this build reaches.
    public func beginBuild() {
        visitedPaths = []
        isBuilding = true
    }

    /// Queues the disappearance of every modifier this build did not reach.
    public func endBuild() {
        guard isBuilding else { return }
        isBuilding = false
        var survivors: [ViewIdentityPath: Entry] = [:]
        survivors.reserveCapacity(entries.count)
        for (path, entry) in entries {
            if visitedPaths.contains(path) {
                survivors[path] = entry
            } else {
                queueDisappearance(of: entry)
            }
        }
        entries = survivors
        visitedPaths = []
    }

    /// Runs what the last build queued: disappearances first, then appearances, task
    /// starts and changes in the order the build reached them.
    ///
    /// An action may write state. That asks for another build instead of running one,
    /// so work queued by that build waits for its own commit.
    public func commit() {
        let due = removals + effects
        removals = []
        effects = []
        for work in due {
            work()
        }
    }

    /// Ends everything: every disappear action runs and every task is cancelled.
    /// Called when a root unmounts.
    public func removeAll() {
        for entry in entries.values {
            queueDisappearance(of: entry)
        }
        entries = [:]
        visitedPaths = []
        isBuilding = false
        effects = []
        commit()
    }

    /// The number of live entries, for tests and diagnostics.
    public var entryCount: Int { entries.count }

    private func queueDisappearance(of entry: Entry) {
        let disappear = entry.disappear
        let cancel = entry.cancel
        entry.cancel = nil
        removals.append {
            cancel?()
            disappear?()
        }
    }

    // MARK: Registration

    /// The entry at `path`, and whether this build is the first to reach it.
    private func entry(at path: ViewIdentityPath) -> (entry: Entry, isNew: Bool) {
        if isBuilding {
            visitedPaths.insert(path)
        }
        if let existing = entries[path] {
            return (existing, false)
        }
        let entry = Entry()
        entries[path] = entry
        return (entry, true)
    }

    /// Calls `action` after the build that first reaches `path` is on screen.
    public func registerAppear(at path: ViewIdentityPath, perform action: @escaping () -> Void) {
        if entry(at: path).isNew {
            effects.append(action)
        }
    }

    /// Calls `action` after the first build that no longer reaches `path`.
    public func registerDisappear(at path: ViewIdentityPath, perform action: @escaping () -> Void) {
        entry(at: path).entry.disappear = action
    }

    /// Starts work when `path` appears and again when `id` changes, cancelling the
    /// previous run; cancels it when `path` disappears.
    ///
    /// - Parameter start: Starts the work and returns what cancels it.
    public func registerTask<ID: Equatable>(
        at path: ViewIdentityPath,
        id: ID,
        start: @escaping () -> (() -> Void)
    ) {
        let (entry, isNew) = entry(at: path)
        if !isNew, let previous = entry.value(as: ID.self), previous == id {
            return
        }
        entry.setValue(id)
        effects.append {
            entry.cancel?()
            entry.cancel = start()
        }
    }

    /// Calls `action` with the old and new value when a build finds `value` changed at
    /// `path`; with `initial`, also when `path` appears.
    public func registerChange<Value: Equatable>(
        at path: ViewIdentityPath,
        of value: Value,
        initial: Bool,
        action: @escaping (Value, Value) -> Void
    ) {
        let (entry, isNew) = entry(at: path)
        guard !isNew, let previous = entry.value(as: Value.self) else {
            entry.setValue(value)
            if initial {
                effects.append { action(value, value) }
            }
            return
        }
        guard previous != value else { return }
        entry.setValue(value)
        effects.append { action(previous, value) }
    }
}

/// The installed lifecycle store, as ``StateSlotStorage`` holds the state store.
@_spi(Rendering)
public enum ViewLifecycleStorage {
    nonisolated(unsafe) private static var store: ViewLifecycleStore?

    public static func install(_ store: ViewLifecycleStore) {
        self.store = store
    }

    public static func clear() {
        store = nil
    }

    public static var active: ViewLifecycleStore? { store }
}
