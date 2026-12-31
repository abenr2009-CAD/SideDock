import XCTest
@testable import SideDockCore

final class SideDockTransferIdentifiersTests: XCTestCase {
    func testRewritesAppAndExtensionIdentifiers() {
        XCTAssertEqual(SideDockTransferIdentifiers.rewrite("com.app.ABCDE12345", from: "com.app.ABCDE12345", to: "com.app"), "com.app")
        XCTAssertEqual(SideDockTransferIdentifiers.rewrite("com.app.ABCDE12345.Widget", from: "com.app.ABCDE12345", to: "com.app"),
                       "com.app.Widget")
    }

    func testLeavesUnrelatedIdentifiersAlone() {
        XCTAssertNil(SideDockTransferIdentifiers.rewrite("com.application", from: "com.app", to: "com.other"))
        XCTAssertNil(SideDockTransferIdentifiers.rewrite("org.example", from: "com.app", to: "com.other"))
    }
}
