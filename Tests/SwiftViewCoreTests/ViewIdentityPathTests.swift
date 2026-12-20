//
//  ViewIdentityPathTests.swift
//  swift-view-core
//

import Testing
import SwiftViewCore

@Suite struct ViewIdentityPathTests {
    @Test func appendingKeepsOrder() {
        let path = ViewIdentityPath.root.appending(.body).appending(.child(2)).appending(.branch(true))
        #expect(path.components == [.body, .child(2), .branch(true)])
    }

    @Test func siblingsAndBranchesDiffer() {
        let base = ViewIdentityPath.root.appending(.content)
        #expect(base.appending(.child(0)) != base.appending(.child(1)))
        #expect(base.appending(.branch(true)) != base.appending(.branch(false)))
        #expect(base.appending(.identified(.int(1))) != base.appending(.identified(.string("1"))))
    }
}
