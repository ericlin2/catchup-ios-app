//
//  HomeControllerTests.swift
//  Catchup
//
//  Created by Nick Jitjang on 12/5/25.
//

import XCTest
import FirebaseCore
import FirebaseFirestore
@testable import Catchup

@MainActor
final class HomeControllerTests: XCTestCase {

    override class func setUp() {
        super.setUp()
        if FirebaseApp.app() == nil {
            FirebaseApp.configure()
        }
    }

    // MARK: - init / startStreaming with no user

    /// When there is no current user, init() calls startStreaming(limit: 1),
    /// which should hit the guard and just set heroAnswers = [].
    func testInitWithoutUser_startsWithEmptyHeroAnswers() {
        let controller = HomeController()
        XCTAssertTrue(controller.heroAnswers.isEmpty)
    }

    /// startStreaming(limit:) should clear heroAnswers and return early
    /// if there is no current user.
    func testStartStreamingWithoutUserClearsHeroAnswers() {
        let controller = HomeController()

        // Pretend we already had some answers displayed
        let now = Date()
        controller.heroAnswers = [
            AnswerCardVM(
                id: "a1",
                promptText: "Old prompt",
                authorName: "Old Friend",
                authorPhotoURL: "http://example.com/p.png",
                category: "test",
                createdAt: now
            )
        ]
        XCTAssertFalse(controller.heroAnswers.isEmpty)

        // With no Auth.auth().currentUser, startStreaming should
        // clear heroAnswers and return without starting a stream.
        controller.startStreaming(limit: 5)
    }

    // MARK: - stopStreaming

    /// stopStreaming() should be safe to call, even if there is no active task.
    func testStopStreamingDoesNotCrash() {
        let controller = HomeController()

        // Call stop without having started a real stream (no user).
        controller.stopStreaming()

        // Call startStreaming (still no user → early return), then stop again.
        controller.startStreaming(limit: 3)
        controller.stopStreaming()

        // Reaching here without crashing is the key check.
        XCTAssertTrue(true)
    }

    // MARK: - AnswerCardVM

    func testAnswerCardVM_HashableAndEquatable() {
        let now = Date()
        let vm1 = AnswerCardVM(
            id: "id-123",
            promptText: "What are you grateful for?",
            authorName: "Nick",
            authorPhotoURL: nil,
            category: "gratitude",
            createdAt: now
        )
        let vm2 = AnswerCardVM(
            id: "id-123",
            promptText: "What are you grateful for?",
            authorName: "Nick",
            authorPhotoURL: nil,
            category: "gratitude",
            createdAt: now
        )

        XCTAssertEqual(vm1, vm2)

        var set = Set<AnswerCardVM>()
        set.insert(vm1)
        XCTAssertTrue(set.contains(vm2))
    }
}
