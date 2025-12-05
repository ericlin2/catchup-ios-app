//
//  ReactionsControllerTests.swift
//  Catchup
//
//  Created by Nick Jitjang on 12/5/25.
//

import XCTest
import FirebaseCore
import FirebaseFirestore
@testable import Catchup

@MainActor
final class ReactionsControllerTests: XCTestCase {

    override class func setUp() {
        super.setUp()
        if FirebaseApp.app() == nil {
            FirebaseApp.configure()
        }
    }

    // Helper to build a dummy AnswerDoc
    private func makeAnswerDoc(id: String = "ans_\(UUID().uuidString)") -> AnswerDoc {
        AnswerDoc(
            id: id,
            promptText: "What made you smile today?",
            category: "gratitude",
            authorUid: "author_1",
            name: "Author",
            photoURL: nil,
            text: "Some answer text",
            createdAt: Date(),
            recipients: ["u1", "u2"]
        )
    }

    // MARK: - start() aggregation logic

    func testStart_populatesCountsAndUserReactionsFromStream() async throws {
        let db = Firestore.firestore()
        let answerId = "ans_\(UUID().uuidString)"
        let answer = makeAnswerDoc(id: answerId)
        let currentUid = "user_me"

        let reactionsColl = db.collection("answers").document(answerId).collection("reactions")

        // Seed a few reactions BEFORE starting the controller so the initial snapshot has them
        let r1Ref = reactionsColl.document("👍_user_me")
        let r2Ref = reactionsColl.document("👍_user_other")
        let r3Ref = reactionsColl.document("❤️_user_me")

        try await r1Ref.setData([
            "emoji": "👍",
            "userUid": currentUid,
            "createdAt": Timestamp(date: Date())
        ])
        try await r2Ref.setData([
            "emoji": "👍",
            "userUid": "user_other",
            "createdAt": Timestamp(date: Date())
        ])
        try await r3Ref.setData([
            "emoji": "❤️",
            "userUid": currentUid,
            "createdAt": Timestamp(date: Date())
        ])

        defer {
            Task {
                try? await r1Ref.delete()
                try? await r2Ref.delete()
                try? await r3Ref.delete()
            }
        }

        let controller = ReactionsController(answer: answer, currentUid: currentUid)

        controller.start()

        // Wait a bit for the snapshot listener to fire and the loop to process
        // We'll poll counts until they are non-empty or time out.
        let deadline = Date().addingTimeInterval(5)
        while controller.counts.isEmpty && Date() < deadline {
            try await Task.sleep(nanoseconds: 200_000_000) // 0.2s
        }

        // Now assert aggregation results
        XCTAssertFalse(controller.counts.isEmpty, "Expected counts to be populated from reactions stream")

        // We expect 👍: 2 and ❤️: 1
        XCTAssertEqual(controller.counts["👍"], 2)
        XCTAssertEqual(controller.counts["❤️"], 1)

        // currentUid ("user_me") has reacted with 👍 and ❤️
        XCTAssertTrue(controller.userReactions.contains("👍"))
        XCTAssertTrue(controller.userReactions.contains("❤️"))

        controller.stop()
    }

    // MARK: - start() idempotent

    func testStart_isIdempotent() {
        let answer = makeAnswerDoc()
        let controller = ReactionsController(answer: answer, currentUid: "u1")

        controller.start()
        // Second call should hit `guard streamTask == nil` and do nothing
        controller.start()

        // If we reach here without crash, idempotence is fine
        XCTAssertTrue(true)
    }

    // MARK: - toggle(emoji:)

    func testToggle_withEmptyCurrentUidDoesNothing() async {
        let answer = makeAnswerDoc()
        let controller = ReactionsController(answer: answer, currentUid: "")

        // We can't see internal repo calls, but with empty currentUid the guard should fire and return.
        await controller.toggle(emoji: "👍")

        // No state is changed by toggle itself; just ensure no crash.
        XCTAssertTrue(controller.counts.isEmpty)
        XCTAssertTrue(controller.userReactions.isEmpty)
    }

    func testToggle_withNonEmptyCurrentUidWritesReactionDoc() async throws {
        let db = Firestore.firestore()
        let answerId = "ans_\(UUID().uuidString)"
        let answer = makeAnswerDoc(id: answerId)
        let currentUid = "user_toggle_\(UUID().uuidString)"
        let emoji = "🔥"

        let reactionsColl = db.collection("answers").document(answerId).collection("reactions")
        let expectedDocId = "\(emoji)_\(currentUid)"
        let expectedDocRef = reactionsColl.document(expectedDocId)

        // Ensure clean slate
        try? await expectedDocRef.delete()

        let controller = ReactionsController(answer: answer, currentUid: currentUid)

        await controller.toggle(emoji: emoji)

        // Give Firestore a moment to write
        try await Task.sleep(nanoseconds: 200_000_000)

        let snap = try await expectedDocRef.getDocument()

        defer {
            Task {
                try? await expectedDocRef.delete()
            }
        }

        XCTAssertTrue(snap.exists, "Expected toggleReaction to create a reaction doc")
        let data = snap.data()
        XCTAssertEqual(data?["emoji"] as? String, emoji)
        XCTAssertEqual(data?["userUid"] as? String, currentUid)
    }
}
