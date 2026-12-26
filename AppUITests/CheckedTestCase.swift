import XCTest

/// A test case that fails if a test ends without having checked anything.
class CheckedTestCase: XCTestCase { // swiftlint:disable:this final_test_case - Others inherit from it.
    /// The number of results that the running test has checked.
    private var checkCount: Int = 0

    override func setUp() {
        super.setUp()
        continueAfterFailure = false
    }

    override func tearDown() {
        XCTAssertGreaterThan(checkCount, 0, "The test ended without checking a result.")
        super.tearDown()
    }

    /// Checks one result, counts it, and reports a failure at the line that asked for it.
    func check( // swiftlint:disable:this test_case_accessibility - The inheriting test cases call it.
        _ condition: Bool,
        _ message: String,
        // swiftlint:disable:next discouraged_default_parameter - Only a default names the caller.
        file: StaticString = #filePath,
        // swiftlint:disable:next discouraged_default_parameter - Only a default names the caller.
        line: UInt = #line
    ) {
        checkCount += 1
        XCTAssertTrue(condition, message, file: file, line: line)
    }
}
