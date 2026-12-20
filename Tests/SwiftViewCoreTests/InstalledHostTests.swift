//
//  InstalledHostTests.swift
//  swift-view-core
//

import Testing

/// Suites that install a `ViewHost` share global hooks, so they nest here and run one
/// test at a time.
@Suite(.serialized) enum InstalledHostTests {}
