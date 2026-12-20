//
//  ViewLifecycleStoreTests.swift
//  swift-view-core
//

import Testing
@_spi(Rendering) import SwiftViewCore

@Suite struct ViewLifecycleStoreTests {
    private let first = ViewIdentityPath.root.appending(.child(0))
    private let second = ViewIdentityPath.root.appending(.child(1))

    @Test func appearRunsOnceAfterCommitAndDisappearWhenNotReached() {
        let store = ViewLifecycleStore()
        var log: [String] = []

        store.beginBuild()
        store.registerAppear(at: first) { log.append("appear") }
        store.registerDisappear(at: second) { log.append("disappear") }
        store.endBuild()
        #expect(log.isEmpty)
        store.commit()
        #expect(log == ["appear"])

        store.beginBuild()
        store.registerAppear(at: first) { log.append("appear again") }
        store.endBuild()
        store.commit()
        #expect(log == ["appear", "disappear"])
    }

    @Test func taskStartsOnAppearRestartsOnNewIDAndCancelsOnDisappear() {
        let store = ViewLifecycleStore()
        var log: [String] = []
        func register(id: Int) {
            store.registerTask(at: first, id: id) {
                log.append("start \(id)")
                return { log.append("cancel \(id)") }
            }
        }

        store.beginBuild(); register(id: 1); store.endBuild(); store.commit()
        store.beginBuild(); register(id: 1); store.endBuild(); store.commit()
        store.beginBuild(); register(id: 2); store.endBuild(); store.commit()
        store.beginBuild(); store.endBuild(); store.commit()

        #expect(log == ["start 1", "cancel 1", "start 2", "cancel 2"])
    }

    @Test func changeReportsOldAndNewValue() {
        let store = ViewLifecycleStore()
        var log: [String] = []
        func register(_ value: String, initial: Bool = false) {
            store.beginBuild()
            store.registerChange(at: first, of: value, initial: initial) { log.append("\($0)->\($1)") }
            store.endBuild()
            store.commit()
        }

        register("a", initial: true)
        register("a")
        register("b")

        #expect(log == ["a->a", "a->b"])
    }

    @Test func removeAllEndsEverything() {
        let store = ViewLifecycleStore()
        var log: [String] = []

        store.beginBuild()
        store.registerDisappear(at: first) { log.append("disappear") }
        store.registerTask(at: second, id: 0) { { log.append("cancel") } }
        store.endBuild()
        store.commit()
        store.removeAll()

        #expect(log.sorted() == ["cancel", "disappear"])
        #expect(store.entryCount == 0)
    }
}
