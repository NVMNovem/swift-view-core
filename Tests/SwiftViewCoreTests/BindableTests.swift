//
//  BindableTests.swift
//  swift-view-core
//

import Testing
@_spi(Rendering) import SwiftViewCore

@Observable
private final class Basket {
    var note = ""
    var address = Address()
}

private struct Address {
    var street = ""
    var number = 1
}

extension InstalledHostTests {
    @Suite struct BindableTests {
        private struct Form {
            @Bindable var basket: Basket
        }

        @Test func aBindingReadsAndWritesAPropertyOfTheObject() {
            let basket = Basket()
            let note = Form(basket: basket).$basket.note
            note.wrappedValue = "no onions"
            #expect(basket.note == "no onions")
            basket.note = "extra sauce"
            #expect(note.wrappedValue == "extra sauce")
        }

        @Test func aBindingReachesIntoAValue() {
            let basket = Basket()
            let address = Bindable(basket).address
            address.street.wrappedValue = "Kerkstraat"
            address.number.wrappedValue += 4
            #expect(basket.address.street == "Kerkstraat")
            #expect(basket.address.number == 5)
            #expect(address.wrappedValue.number == 5)
        }

        @Test func oneCanBeMadeInABody() {
            let basket = Basket()
            @Bindable var bindable = basket
            $bindable.note.wrappedValue = "later"
            #expect(basket.note == "later")
        }

        @Test func aWriteThroughABindingAsksForARebuild() {
            var requests = 0
            let host = ViewHost(requestRebuild: { requests += 1 })
            host.install()
            defer { host.uninstall() }
            let basket = Basket()
            let note = host.build { () -> Binding<String> in
                _ = basket.note
                return Bindable(basket).note
            }
            note.wrappedValue = "changed"
            #expect(requests == 1)
        }

        @Test func aBindingToAMemberOfAStateKeepsTheState() {
            struct Editor {
                @State var address = Address()
            }
            let host = ViewHost(requestRebuild: {})
            host.install()
            defer { host.uninstall() }
            let path = ViewIdentityPath.root.appending(.body)
            func evaluate<Result>(_ body: () -> Result) -> Result {
                StateSlotStorage.markVisited(path)
                let previous = StateSlotStorage.beginScope(path)
                defer { StateSlotStorage.endScope(previous) }
                return body()
            }
            let street = host.build { evaluate { Editor().$address.street } }
            street.wrappedValue = "Dorpsplein"
            let value = host.build { evaluate { Editor().address.street } }
            #expect(value == "Dorpsplein")
        }
    }
}
