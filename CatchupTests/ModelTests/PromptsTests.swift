//
//  PromptsTests.swift
//  Catchup
//
//  Created by Nick Jitjang on 12/5/25.
//
import XCTest
import FirebaseCore
@testable import Catchup

final class PromptsRepositoryTests: XCTestCase {

    override class func setUp() {
        super.setUp()
        // If your tests already configure Firebase somewhere else, you can remove this.
        if FirebaseApp.app() == nil {
            FirebaseApp.configure()
        }
    }

    func testCreateGeneratedPrompt_returnsGeneratedId() async throws {
        let repo = PromptsRepository()

        let id = try await repo.createGeneratedPrompt(
            "What are you most grateful for today?",
            category: .gratitude   // use any real QuestionCategory case you have
        )

        XCTAssertTrue(id.hasPrefix("generated_"))
        XCTAssertGreaterThan(
            id.count,
            "generated_".count,
            "ID should have a numeric timestamp suffix"
        )
    }
}
