//
//  SmartCalendarAgentUITestsLaunchTests.swift
//  SmartCalendarAgentUITests
//
//  Created by Ayush Puthiyavettle on 8/28/25.
//

import XCTest

final class SmartCalendarAgentUITestsLaunchTests: XCTestCase {

    override class var runsForEachTargetApplicationUIConfiguration: Bool {
        true
    }

    override func setUpWithError() throws {
        continueAfterFailure = false
    }

    @MainActor
    func testLaunch() throws {
        let app = XCUIApplication()
        app.launch()



        let attachment = XCTAttachment(screenshot: app.screenshot())
        attachment.name = "Launch Screen"
        attachment.lifetime = .keepAlways
        add(attachment)
    }
}
