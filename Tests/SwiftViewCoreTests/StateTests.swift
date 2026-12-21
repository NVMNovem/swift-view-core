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
