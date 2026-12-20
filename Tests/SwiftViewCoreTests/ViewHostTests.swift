//
//  ViewHostTests.swift
//  swift-view-core
//

import Testing
@_spi(Rendering) import SwiftViewCore

@Observable
final class Thermostat {
    var target = 20
    var unit = "C"
}

extension InstalledHostTests {
    @Suite struct ViewHostTests {
        private struct Flag {
            @State var isOn = false
        }

        @Test func writesAreFoldedIntoOneRequest() {
            var requests = 0
            let host = ViewHost(requestRebuild: { requests += 1 })
            host.install()
            defer { host.uninstall() }

            let flag = host.build {
                let previous = StateSlotStorage.beginScope(.root)
                defer { StateSlotStorage.endScope(previous) }
                let flag = Flag()
                _ = flag.isOn
                return flag
            }
            flag.isOn = true
            flag.isOn = false
            flag.isOn = true

            #expect(requests == 1)
            #expect(host.needsRebuild)
            host.build {}
            #expect(!host.needsRebuild)
            flag.isOn = false
            #expect(requests == 2)
        }

        @Test func observedPropertyRequestsRebuild() {
            var requests = 0
            let host = ViewHost(requestRebuild: { requests += 1 })
            host.install()
            defer { host.uninstall() }
            let model = Thermostat()

            _ = host.build { model.target }
            model.unit = "F"
            #expect(requests == 0)
            model.target = 21
            #expect(requests == 1)
            model.target = 22
            #expect(requests == 1)
        }

        @Test func onlyTheNewestBuildReportsChanges() {
            var requests = 0
            let host = ViewHost(requestRebuild: { requests += 1 })
            host.install()
            defer { host.uninstall() }
            let model = Thermostat()

            _ = host.build { model.unit }
            _ = host.build { model.target }
            model.unit = "F"
            #expect(requests == 0)
        }
    }
}
