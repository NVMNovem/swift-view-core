//
//  ViewHost.swift
//  swift-view-core
//

import SwiftObservation

/// The renderer-neutral half of a mounted root: it owns state and lifecycle, runs
/// builds under observation tracking, and folds every invalidation into one rebuild.
///
/// A framework's runtime owns one host per mounted root and drives it like this:
///
/// 1. ``install()`` once, before the first build.
/// 2. ``build(_:)`` to evaluate the view tree. It returns whatever the closure returns,
///    usually the lowered tree, and remembers which `@Observable` properties and which
///    view paths the build reached.
/// 3. Bring the screen up to date, then ``commit()`` to run the lifecycle work the build
///    queued.
/// 4. When ``needsRebuild`` becomes `true`, the host has called `requestRebuild` once.
///    The runtime builds again at its next refresh, not inside the call.
///
/// A `State` write and a change to an observed property both land in
/// ``setNeedsRebuild()``. However many arrive before the runtime rebuilds, they share
/// one rebuild, which reads every value as it is by then. That is also what makes it
/// safe to answer Observation's `willSet`: the rebuild cannot run before the new value
/// is stored.
///
/// Everything here, including every write to observed models, must happen on the one
/// UI task that owns the renderer. SwiftObservation keeps its tracking state in a
/// global under Embedded Swift and does not lock.
@_spi(Rendering)
public final class ViewHost {
    /// Owns `@State` storage for everything mounted under the root.
    public let stateSlots = StateSlotStore()
    /// Owns what `onAppear`, `onDisappear`, `task` and `onChange` remember.
    public let lifecycle = ViewLifecycleStore()

    /// Whether something changed since the last build.
    public private(set) var needsRebuild = false

    private let requestRebuild: () -> Void
    private var isBuilding = false
    /// Counts builds, so a change reported against an older build can be told apart
    /// from one against the tree on screen.
    private var generation = 0
    private let weakSelf = WeakReference<ViewHost>()

    /// - Parameter requestRebuild: Called when ``needsRebuild`` turns `true`. It must
    ///   not rebuild synchronously; it arranges for a rebuild at the next refresh.
    public init(requestRebuild: @escaping () -> Void) {
        self.requestRebuild = requestRebuild
        weakSelf.object = self
    }

    deinit {
        weakSelf.object = nil
    }

    /// Makes this host the one `State`, the lifecycle modifiers and invalidation use.
    public func install() {
        StateSlotStorage.install(stateSlots)
        ViewLifecycleStorage.install(lifecycle)
        let weakSelf = weakSelf
        ViewInvalidation.install {
            weakSelf.object?.setNeedsRebuild()
        }
    }

    /// Ends the root: runs every disappear action, cancels every task, releases every
    /// state and uninstalls the hooks.
    public func uninstall() {
        generation &+= 1
        needsRebuild = false
        ViewInvalidation.clear()
        StateSlotStorage.clear()
        ViewLifecycleStorage.clear()
        lifecycle.removeAll()
        stateSlots.releaseAll()
    }

    /// Runs one build: evaluates `body` while recording reached views and observed
    /// properties, then releases the state of views the build no longer reached and
    /// queues their disappearance.
    public func build<Result>(_ body: () -> Result) -> Result {
        needsRebuild = false
        isBuilding = true
        stateSlots.beginBuild()
        lifecycle.beginBuild()
        defer {
            lifecycle.endBuild()
            stateSlots.endBuild()
            isBuilding = false
        }
        generation &+= 1
        let signal = ObservedChangeSignal(host: weakSelf, generation: generation)
        return withObservationTracking(body) {
            signal.fire()
        }
    }

    /// Runs the lifecycle work the last build queued. Call it once the screen shows
    /// that build.
    public func commit() {
        lifecycle.commit()
    }

    /// Asks for one rebuild. Further calls before the rebuild do nothing.
    public func setNeedsRebuild() {
        guard !needsRebuild else { return }
        needsRebuild = true
        requestRebuild()
    }

    /// Answers a change to something the build of `generation` read.
    ///
    /// There is no public way to withdraw a tracking registration, so every build
    /// leaves one behind until something it read changes. Only the newest build's
    /// report counts; an older one tracked a tree that is no longer on screen.
    fileprivate func observedChange(in generation: Int) {
        guard generation == self.generation else { return }
        setNeedsRebuild()
    }
}

/// A reference that does not keep its object alive, for callbacks that may outlive it.
///
/// Embedded Swift has no `weak`, so the object clears the reference in its `deinit`.
final class WeakReference<Object: AnyObject> {
    private var reference: Unmanaged<Object>?

    var object: Object? {
        get { reference?.takeUnretainedValue() }
        set { reference = newValue.map { Unmanaged.passUnretained($0) } }
    }
}

/// What Observation calls back. Observation wants a sendable closure; the threading
/// model keeps every model write, and so every call, on the UI task.
private final class ObservedChangeSignal: @unchecked Sendable {
    private let host: WeakReference<ViewHost>
    private let generation: Int

    init(host: WeakReference<ViewHost>, generation: Int) {
        self.host = host
        self.generation = generation
    }

    func fire() {
        host.object?.observedChange(in: generation)
    }
}
