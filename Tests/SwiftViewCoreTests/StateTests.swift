//
//  StateTests.swift
//  swift-view-core
//

import Testing
@_spi(Rendering) import SwiftViewCore

extension InstalledHostTests {
    @Suite struct StateTests {
        /// Evaluates `body` as the body of the view at `path`, as a framework's `View` does.
        private func evaluate<Result>(at path: ViewIdentityPath, _ body: () -> Result) -> Result {
            StateSlotStorage.markVisited(path)
            let previous = StateSlotStorage.beginScope(path)
            defer { StateSlotStorage.endScope(previous) }
            return body()
        }

        private struct Counter {
            @State var count = 0
        }

        private struct Seeded {
            @State var count: Int
            @State var name: String

            init(count: Int) {
                _count = State(initialValue: count)
                _name = State(initialValue: "n\(count)")
            }
        }

        @Test func initialValueSeedsAStateAndLaterValuesAreIgnored() {
            let host = ViewHost(requestRebuild: {})
            host.install()
            defer { host.uninstall() }
            let path = ViewIdentityPath.root.appending(.body)

            host.build { evaluate(at: path) {
                let view = Seeded(count: 3)
                view.count += 1
                _ = view.name
            } }
            let (count, name) = host.build { evaluate(at: path) {
                let view = Seeded(count: 10)
                return (view.count, view.name)
            } }

            #expect(count == 4)
            #expect(name == "n3")
            #expect(host.stateSlots.slotCount == 2)
        }

        @Test func optionalIdentity() {
            #expect(Optional(4).viewIdentityToken == 4.viewIdentityToken)
            #expect(Optional<Int>.none.viewIdentityToken != 0.viewIdentityToken)
            #expect(Optional<String>.none.viewIdentityToken != "".viewIdentityToken)
            #expect(Optional<String>.none.viewIdentityToken == Optional<Int>.none.viewIdentityToken)
        }

        @Test func stateSurvivesRebuildAtSamePath() {
            let host = ViewHost(requestRebuild: {})
            host.install()
            defer { host.uninstall() }
            let path = ViewIdentityPath.root.appending(.body)

            host.build { evaluate(at: path) { Counter().count += 1 } }
            let value = host.build { evaluate(at: path) { Counter().count } }

            #expect(value == 1)
            #expect(host.stateSlots.slotCount == 1)
        }

        @Test func stateIsReleasedWhenPathIsNotReached() {
            let host = ViewHost(requestRebuild: {})
            host.install()
            defer { host.uninstall() }
            let shown = ViewIdentityPath.root.appending(.branch(true))

            host.build { evaluate(at: shown) { Counter().count = 5 } }
            host.build { evaluate(at: .root.appending(.branch(false))) {} }
            let value = host.build { evaluate(at: shown) { Counter().count } }

            #expect(value == 0)
        }

        @Test func differentPathsHaveDifferentState() {
            let host = ViewHost(requestRebuild: {})
            host.install()
            defer { host.uninstall() }
            let first = ViewIdentityPath.root.appending(.identified(.int(1)))
            let second = ViewIdentityPath.root.appending(.identified(.int(2)))

            let values = host.build {
                evaluate(at: first) { Counter().count = 1 }
                evaluate(at: second) { Counter().count = 2 }
                return (evaluate(at: first) { Counter().count }, evaluate(at: second) { Counter().count })
            }

            #expect(values == (1, 2))
        }

        @Test func bindingWritesThroughToState() {
            let host = ViewHost(requestRebuild: {})
            host.install()
            defer { host.uninstall() }
            let path = ViewIdentityPath.root

            let binding = host.build { evaluate(at: path) { Counter().$count } }
            binding.wrappedValue = 7
            let value = host.build { evaluate(at: path) { Counter().count } }

            #expect(value == 7)
        }

        /// A view whose `body` only mentions its state inside the closures of a binding.
        private struct Capitals {
            @State var code = ""

            var body: Binding<String> {
                Binding(get: { code }, set: { code = $0 + "!" })
            }
        }

        /// What reads the binding is another view, or a framework after every `body` ran.
        @Test(arguments: [ViewIdentityPath.root.appending(.child(0)).appending(.body), nil])
        func stateBehindABindingOfClosuresBelongsToItsOwnView(reader: ViewIdentityPath?) {
            let host = ViewHost(requestRebuild: {})
            host.install()
            defer { host.uninstall() }
            let owner = ViewIdentityPath.root.appending(.body)

            func build() -> Binding<String> {
                host.build {
                    let binding = evaluate(at: owner) { Capitals().body }
                    if let reader {
                        _ = evaluate(at: reader) { binding.wrappedValue }
                    } else {
                        _ = binding.wrappedValue
                    }
                    return binding
                }
            }
            build().wrappedValue = "ab"
            #expect(build().wrappedValue == "ab!")

            // Without the view that read it, and by the view itself.
            let value = host.build { evaluate(at: owner) { Capitals().code } }
            #expect(value == "ab!")
            #expect(host.stateSlots.slotCount == 1)
        }

        @Test func twoReadersOfABindingShareTheState() {
            let host = ViewHost(requestRebuild: {})
            host.install()
            defer { host.uninstall() }
            let first = ViewIdentityPath.root.appending(.child(0))
            let second = ViewIdentityPath.root.appending(.child(1))

            func build(readers: [ViewIdentityPath]) -> [String] {
                host.build {
                    let binding = evaluate(at: .root) { Capitals().body }
                    return readers.map { reader in evaluate(at: reader) { binding.wrappedValue } }
                }
            }
            _ = build(readers: [first, second])
            host.build { evaluate(at: .root) { Capitals().body } }.wrappedValue = "ab"
            #expect(build(readers: [second, first]) == ["ab!", "ab!"])
        }

        /// A view whose `body` reads its state only while it is expanded, and always
        /// hands out an action that writes it.
        private struct Visits {
            var isExpanded: Bool
            @State var count = 0

            var body: (shown: Int?, action: () -> Void, owner: StateSlotOwner?) {
                (isExpanded ? count : nil, { count += 1 }, StateSlotStorage.currentOwner)
            }
        }

        @Test func actionOfAViewWritesAStateItsBodyDidNotRead() {
            let host = ViewHost(requestRebuild: {})
            host.install()
            defer { host.uninstall() }
            let path = ViewIdentityPath.root.appending(.body)

            // Each build makes the view again, and the action runs after the build.
            for _ in 0..<3 {
                let view = host.build { evaluate(at: path) { Visits(isExpanded: false).body } }
                view.owner!.run(view.action)
            }
            let shown = host.build { evaluate(at: path) { Visits(isExpanded: true).body.shown } }
            #expect(shown == 3)
            #expect(host.stateSlots.slotCount == 1)
        }

        @Test func actionWithoutItsOwnerLosesWhatItWrote() {
            let host = ViewHost(requestRebuild: {})
            host.install()
            defer { host.uninstall() }
            let path = ViewIdentityPath.root.appending(.body)

            host.build { evaluate(at: path) { Visits(isExpanded: false).body } }.action()
            let shown = host.build { evaluate(at: path) { Visits(isExpanded: true).body.shown } }
            #expect(shown == 0)
        }

        @Test func actionOfAViewThatLeftDoesNotBringItsStateBack() {
            let host = ViewHost(requestRebuild: {})
            host.install()
            defer { host.uninstall() }
            let path = ViewIdentityPath.root.appending(.body)

            let view = host.build { evaluate(at: path) { Visits(isExpanded: false).body } }
            host.build {}
            view.owner!.run(view.action)
            #expect(host.stateSlots.slotCount == 0)
            let shown = host.build { evaluate(at: path) { Visits(isExpanded: true).body.shown } }
            #expect(shown == 0)
        }

        @Test @MainActor func taskOfAViewWritesAStateItsBodyDidNotRead() async {
            let host = ViewHost(requestRebuild: {})
            host.install()
            defer { host.uninstall() }
            let path = ViewIdentityPath.root.appending(.body)

            let view = host.build { evaluate(at: path) { Visits(isExpanded: false).body } }
            await view.owner!.runTask {
                await Task.yield()
                view.action()
            }
            let shown = host.build { evaluate(at: path) { Visits(isExpanded: true).body.shown } }
            #expect(shown == 1)
        }

        @Test @MainActor func taskMadeInAnActionWritesAStateItsBodyDidNotRead() async {
            let host = ViewHost(requestRebuild: {})
            host.install()
            defer { host.uninstall() }
            let path = ViewIdentityPath.root.appending(.body)

            let view = host.build { evaluate(at: path) { Visits(isExpanded: false).body } }
            let task = view.owner!.runAction { Task { view.action() } }
            await task.value
            let shown = host.build { evaluate(at: path) { Visits(isExpanded: true).body.shown } }
            #expect(shown == 1)
        }

        /// A binding that is written before anything reads it.
        @Test func aBindingOfClosuresKeepsAFirstWrite() {
            let host = ViewHost(requestRebuild: {})
            host.install()
            defer { host.uninstall() }

            host.build { evaluate(at: .root) { Capitals().body } }.wrappedValue = "ab"
            let value = host.build { evaluate(at: .root) { Capitals().code } }
            #expect(value == "ab!")
        }

        /// Another store, as a framework may keep for a list row.
        @Test func aBindingOfClosuresKeepsItsStore() {
            let host = ViewHost(requestRebuild: {})
            host.install()
            defer { host.uninstall() }
            let row = StateSlotStore()

            func build(_ read: (Binding<String>) -> Void) {
                row.beginBuild()
                let binding = host.build {
                    StateSlotStorage.install(row)
                    let binding = evaluate(at: .root) { Capitals().body }
                    StateSlotStorage.install(host.stateSlots)
                    return binding
                }
                read(binding)
                row.endBuild()
            }
            build { $0.wrappedValue = "ab" }
            build { #expect($0.wrappedValue == "ab!") }
            #expect(row.slotCount == 1)
            #expect(host.stateSlots.slotCount == 0)
        }

        @Test func aBindingFromAViewThatLeftDoesNotBringItsStateBack() {
            let host = ViewHost(requestRebuild: {})
            host.install()
            defer { host.uninstall() }
            let shown = ViewIdentityPath.root.appending(.branch(true))

            let stale = host.build { evaluate(at: shown) { Capitals().body } }
            host.build { evaluate(at: .root.appending(.branch(false))) {} }
            stale.wrappedValue = "ab"
            #expect(stale.wrappedValue == "ab!", "it still has a value of its own")
            let value = host.build { evaluate(at: shown) { Capitals().code } }
            #expect(value == "")
        }

        @Test func aBindingMayMountAnotherRoot() {
            let first = ViewHost(requestRebuild: {})
            let second = ViewHost(requestRebuild: {})
            first.install()
            defer { second.uninstall() }

            let binding = first.build {
                evaluate(at: .root) {
                    Binding(get: { 0 }, set: { _ in
                        first.uninstall()
                        second.install()
                    })
                }
            }
            binding.wrappedValue = 1
            second.build { evaluate(at: .root) { Counter().count = 3 } }
            #expect(second.stateSlots.slotCount == 1)
        }

        /// The value is only asked for when something needs it.
        @Test func makingABindingDoesNotReadIt() {
            let host = ViewHost(requestRebuild: {})
            host.install()
            defer { host.uninstall() }
            var reads = 0
            _ = host.build {
                evaluate(at: .root) { Binding(get: { reads += 1; return 1 }, set: { _ in }) }
            }
            #expect(reads == 0)
        }

        @Test func readingABindingLeavesTheCurrentViewAsItWas() {
            let host = ViewHost(requestRebuild: {})
            host.install()
            defer { host.uninstall() }
            let reader = ViewIdentityPath.root.appending(.child(0))

            for round in 0..<2 {
                let count = host.build {
                    let binding = evaluate(at: .root) { Capitals().body }
                    return evaluate(at: reader) {
                        _ = binding.wrappedValue
                        let counter = Counter()
                        counter.count += 1
                        return counter.count
                    }
                }
                #expect(count == round + 1)
            }
        }

        @Test func withoutHostStateHasPrivateBox() {
            let counter = Counter()
            counter.count = 3
            #expect(counter.count == 3)
            #expect(Counter().count == 0)
        }

        @Test func constantBindingIgnoresWrites() {
            let binding = Binding.constant(4)
            binding.wrappedValue = 9
            #expect(binding.wrappedValue == 4)
        }
    }
}
