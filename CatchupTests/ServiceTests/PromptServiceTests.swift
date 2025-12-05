//
//  PromptServiceTests.swift
//  Catchup
//
//  Created by Eric Lin on 12/3/25.
//


import XCTest
import FirebaseCore
@testable import Catchup

final class FirestorePromptServiceTests: XCTestCase {

    override class func setUp() {
        super.setUp()
        if FirebaseApp.app() == nil {
            FirebaseApp.configure()
        }
    }

    func testGenerateQuestion_returnsNonEmptyQuestion() async throws {
        // Use a category that you know exists in
        // Firestore under collection("questions")/document(rawValue)
        let category: QuestionCategory = .gratitude // <- adjust to one of your real cases

        let service = FirestorePromptService()

        let question = try await service.generateQuestion(for: category)

        XCTAssertFalse(question.isEmpty, "Expected a non-empty question string")
    }
}
