import XCTest
@testable import FritzTVKit

final class SetupWizardTests: XCTestCase {
    func testSchrittfolgeVorwaerts() {
        var wizard = SetupWizard()
        XCTAssertTrue(wizard.isFirst)
        var seen: [SetupWizard.Step] = [wizard.step]
        while !wizard.isLast {
            wizard.advance()
            seen.append(wizard.step)
        }
        XCTAssertEqual(seen, [.welcome, .connection, .options, .controls, .done])
    }

    func testGrenzenBleibenStehen() {
        var wizard = SetupWizard()
        wizard.goBack()
        XCTAssertEqual(wizard.step, .welcome)

        wizard = SetupWizard(step: .done)
        wizard.advance()
        XCTAssertEqual(wizard.step, .done)
        wizard.goBack()
        XCTAssertEqual(wizard.step, .controls)
    }

    func testStartetNurBeiFrischerInstallation() {
        XCTAssertTrue(SetupWizard.isNeeded(completed: false, hasWatchedBefore: false))
        XCTAssertFalse(SetupWizard.isNeeded(completed: false, hasWatchedBefore: true))
        XCTAssertFalse(SetupWizard.isNeeded(completed: true, hasWatchedBefore: false))
    }
}
