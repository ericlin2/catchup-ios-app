//
//  AnswerTests.swift
//  Catchup
//
//  Created by Nick Jitjang on 12/5/25.
//
import XCTest
import FirebaseCore
import FirebaseFirestore
@testable import Catchup

final class AnswersRepositoryTests: XCTestCase {

    override class func setUp() {
        super.setUp()
        if FirebaseApp.app() == nil {
            FirebaseApp.configure()
        }
    }

    // MARK: - createAnswer

    func testCreateAnswer_writesExpectedFields() async throws {
        let repo = AnswersRepository()
        let db = Firestore.firestore()

        let now = Date()
        let user = User(
            uid: "u_\(UUID().uuidString)",
            displayName: "Nick",
            username: "nick",
            password_hash: nil,
            photoURL: "http://example.com/p.png",
            createdAt: now,
            updatedAt: now,
            stats: .init(answersCount: 0, friendsCount: 0, streakDays: 0),
            settings: .init(inAppNotification: true, pushEnabled: true, timezone: "UTC")
        )

        let promptText = "What are you most grateful for today?"
        let category: String? = "gratitude"
        let text = "I’m grateful for my family."
        let recipients = ["friend1", "friend2"]

        let answerId = try await repo.createAnswer(
            promptText: promptText,
            category: category,
            author: user,
            text: text,
            recipients: recipients
        )

        let docRef = db.collection("answers").document(answerId)
        let snap = try await docRef.getDocument()

        // Best-effort cleanup
        defer { Task { try? await docRef.delete() } }

        XCTAssertTrue(snap.exists, "Answer document should exist after createAnswer")

        guard let data = snap.data() else {
            XCTFail("Expected answer document to have data")
            return
        }

        XCTAssertEqual(data["promptText"] as? String, promptText)
        XCTAssertEqual(data["category"] as? String, category)
        XCTAssertEqual(data["authorUid"] as? String, user.uid)
        XCTAssertEqual(data["name"] as? String, user.displayName)
        XCTAssertEqual(data["photoURL"] as? String, user.photoURL)
        XCTAssertEqual(data["text"] as? String, text)
        XCTAssertEqual(data["recipients"] as? [String], recipients)

        let createdAt = data["createdAt"] as? Timestamp
        XCTAssertNotNil(createdAt, "createdAt should be stored as Timestamp")
    }

    // MARK: - toggleReaction

    func testToggleReaction_addsThenRemovesReactionDoc() async throws {
        let repo = AnswersRepository()
        let db = Firestore.firestore()

        let answerId = "test_answer_\(UUID().uuidString)"
        let emoji = "❤️"
        let userUid = "u_\(UUID().uuidString)"

        let reactionsRef = db.collection("answers")
            .document(answerId)
            .collection("reactions")

        let docId = "\(emoji)_\(userUid)"
        let docRef = reactionsRef.document(docId)

        // Clean start
        try? await docRef.delete()

        // 1) First toggle → create reaction
        try await repo.toggleReaction(
            for: answerId,
            emoji: emoji,
            userUid: userUid
        )

        var snap = try await docRef.getDocument()
        XCTAssertTrue(snap.exists, "Reaction document should exist after first toggle")

        let data = snap.data()
        XCTAssertEqual(data?["emoji"] as? String, emoji)
        XCTAssertEqual(data?["userUid"] as? String, userUid)
        XCTAssertNotNil(data?["createdAt"] as? Timestamp)

        // 2) Second toggle → delete reaction
        try await repo.toggleReaction(
            for: answerId,
            emoji: emoji,
            userUid: userUid
        )

        snap = try await docRef.getDocument()
        XCTAssertFalse(snap.exists, "Reaction document should be deleted after second toggle")

        // Cleanup the answer doc if it exists
        let answerDocRef = db.collection("answers").document(answerId)
        try? await answerDocRef.delete()
    }

    // MARK: - addComment

    func testAddComment_createsCommentDocument() async throws {
        let repo = AnswersRepository()
        let db = Firestore.firestore()

        let answerId = "test_answer_\(UUID().uuidString)"
        let answerRef = db.collection("answers").document(answerId)

        // Create a minimal parent answer doc
        try await answerRef.setData([
            "promptText": "temp",
            "authorUid": "author",
            "name": "Author",
            "text": "answer text",
            "createdAt": Timestamp(date: Date()),
            "recipients": []
        ])

        let authorUid = "commenter_\(UUID().uuidString)"
        let authorName = "Commenter"
        let text = "Nice answer!"

        try await repo.addComment(
            to: answerId,
            authorUid: authorUid,
            authorName: authorName,
            text: text
        )

        let commentsRef = answerRef.collection("comments")
        let snapshot = try await commentsRef.getDocuments()

        defer {
            Task {
                for doc in snapshot.documents {
                    try? await doc.reference.delete()
                }
                try? await answerRef.delete()
            }
        }

        XCTAssertFalse(snapshot.documents.isEmpty, "Expected at least one comment")

        let commentData = snapshot.documents.first?.data()
        XCTAssertEqual(commentData?["authorUid"] as? String, authorUid)
        XCTAssertEqual(commentData?["authorName"] as? String, authorName)
        XCTAssertEqual(commentData?["text"] as? String, text)
        XCTAssertNotNil(commentData?["createdAt"] as? Timestamp)
    }

    // MARK: - receivedAnswersStream

    func testReceivedAnswersStream_yieldsCreatedAnswer() async throws {
        let repo = AnswersRepository()
        let db = Firestore.firestore()

        let receiverUid = "receiver_\(UUID().uuidString)"
        let now = Date()
        let author = User(
            uid: "author_\(UUID().uuidString)",
            displayName: "Author",
            username: "authoruser",
            password_hash: nil,
            photoURL: nil,
            createdAt: now,
            updatedAt: now,
            stats: .init(answersCount: 0, friendsCount: 0, streakDays: 0),
            settings: .init(inAppNotification: true, pushEnabled: true, timezone: "UTC")
        )

        let promptText = "Prompt for receiver"
        let text = "Answer to receiver"

        let answerId = try await repo.createAnswer(
            promptText: promptText,
            category: "test",
            author: author,
            text: text,
            recipients: [receiverUid]
        )

        let answersRef = db.collection("answers").document(answerId)
        defer { Task { try? await answersRef.delete() } }

        let stream = repo.receivedAnswersStream(for: receiverUid)
        var iterator = stream.makeAsyncIterator()
        let firstBatch = try await iterator.next()

        guard let answers = firstBatch else {
            XCTFail("Expected at least one batch of answers from stream")
            return
        }

        XCTAssertTrue(
            answers.contains { $0.id == answerId },
            "Streamed answers should contain the newly created answer for receiver"
        )
    }

    // MARK: - sentAnswersStream

    func testSentAnswersStream_yieldsCreatedAnswer() async throws {
        let repo = AnswersRepository()
        let db = Firestore.firestore()

        let senderUid = "sender_\(UUID().uuidString)"
        let now = Date()
        let author = User(
            uid: senderUid,
            displayName: "Sender",
            username: "senderuser",
            password_hash: nil,
            photoURL: nil,
            createdAt: now,
            updatedAt: now,
            stats: .init(answersCount: 0, friendsCount: 0, streakDays: 0),
            settings: .init(inAppNotification: true, pushEnabled: true, timezone: "UTC")
        )

        let promptText = "Prompt from sender"
        let text = "Answer from sender"

        let answerId = try await repo.createAnswer(
            promptText: promptText,
            category: "test",
            author: author,
            text: text,
            recipients: ["someone"]
        )

        let answerRef = db.collection("answers").document(answerId)
        defer { Task { try? await answerRef.delete() } }

        let stream = repo.sentAnswersStream(for: senderUid)
        var iterator = stream.makeAsyncIterator()
        let firstBatch = try await iterator.next()

        guard let answers = firstBatch else {
            XCTFail("Expected at least one batch of sent answers")
            return
        }

        XCTAssertTrue(
            answers.contains { $0.id == answerId },
            "Sent answers stream should contain the newly created answer"
        )
    }

    // MARK: - commentsStream

    func testCommentsStream_yieldsAddedComment() async throws {
        let repo = AnswersRepository()
        let db = Firestore.firestore()

        let answerId = "test_answer_\(UUID().uuidString)"
        let answerRef = db.collection("answers").document(answerId)

        try await answerRef.setData([
            "promptText": "temp",
            "authorUid": "author",
            "name": "Author",
            "text": "answer text",
            "createdAt": Timestamp(date: Date()),
            "recipients": []
        ])

        let authorUid = "commenter_\(UUID().uuidString)"
        let authorName = "Commenter"
        let text = "Streaming comment!"

        try await repo.addComment(
            to: answerId,
            authorUid: authorUid,
            authorName: authorName,
            text: text
        )

        let stream = repo.commentsStream(for: answerId)
        var iterator = stream.makeAsyncIterator()
        let firstBatch = try await iterator.next()

        defer {
            Task {
                let commentsRef = answerRef.collection("comments")
                let snapshot = try? await commentsRef.getDocuments()
                snapshot?.documents.forEach { doc in
                    Task { try? await doc.reference.delete() }
                }
                try? await answerRef.delete()
            }
        }

        guard let comments = firstBatch else {
            XCTFail("Expected at least one batch of comments from stream")
            return
        }

        XCTAssertFalse(comments.isEmpty, "Comments stream should include the added comment")
    }

    // MARK: - reactionsStream

    func testReactionsStream_yieldsReactionAfterToggle() async throws {
        let repo = AnswersRepository()
        let db = Firestore.firestore()

        let answerId = "test_answer_\(UUID().uuidString)"
        let answerRef = db.collection("answers").document(answerId)

        // Minimal parent doc
        try await answerRef.setData([
            "promptText": "temp",
            "authorUid": "author",
            "name": "Author",
            "text": "answer text",
            "createdAt": Timestamp(date: Date()),
            "recipients": []
        ])

        let emoji = "🔥"
        let userUid = "reactor_\(UUID().uuidString)"

        // Add reaction via toggle
        try await repo.toggleReaction(for: answerId, emoji: emoji, userUid: userUid)

        let stream = repo.reactionsStream(for: answerId)
        var iterator = stream.makeAsyncIterator()
        let firstBatch = try await iterator.next()

        defer {
            Task {
                let reactionsRef = answerRef.collection("reactions")
                let snapshot = try? await reactionsRef.getDocuments()
                snapshot?.documents.forEach { doc in
                    Task { try? await doc.reference.delete() }
                }
                try? await answerRef.delete()
            }
        }

        guard let reactions = firstBatch else {
            XCTFail("Expected at least one batch of reactions from stream")
            return
        }

        XCTAssertFalse(reactions.isEmpty, "Reactions stream should include the added reaction")
    }
    func testAnswer_idMatchesAnswerId() {
            let date = Date(timeIntervalSince1970: 1_700_000_000)
            let answer = Answer(
                answerId: "ans_123",
                promptId: "prompt_1",
                promptText: "What made you smile today?",
                authorUid: "author_1",
                name: "Nick",
                photoURL: "http://example.com/p.png",
                text: "Seeing my friends.",
                createdAt: date,
                recipients: ["u1", "u2"]
            )

            XCTAssertEqual(answer.id, "ans_123")
            XCTAssertEqual(answer.answerId, "ans_123")
            XCTAssertEqual(answer.promptId, "prompt_1")
            XCTAssertEqual(answer.promptText, "What made you smile today?")
            XCTAssertEqual(answer.authorUid, "author_1")
            XCTAssertEqual(answer.name, "Nick")
            XCTAssertEqual(answer.photoURL, "http://example.com/p.png")
            XCTAssertEqual(answer.text, "Seeing my friends.")
            XCTAssertEqual(answer.createdAt, date)
            XCTAssertEqual(answer.recipients, ["u1", "u2"])
        }

        func testAnswerMapper_toDictMapsAllFields() {
            let createdAt = Date(timeIntervalSince1970: 1_700_000_123)
            let answer = Answer(
                answerId: "ans_456",
                promptId: "prompt_2",
                promptText: "What are you grateful for?",
                authorUid: "author_2",
                name: "Alice",
                photoURL: "http://example.com/avatar.png",
                text: "Family and friends.",
                createdAt: createdAt,
                recipients: ["r1", "r2", "r3"]
            )

            let dict = AnswerMapper.toDict(answer)

            XCTAssertEqual(dict["promptId"] as? String, "prompt_2")
            XCTAssertEqual(dict["promptText"] as? String, "What are you grateful for?")
            XCTAssertEqual(dict["authorUid"] as? String, "author_2")
            XCTAssertEqual(dict["name"] as? String, "Alice")
            XCTAssertEqual(dict["photoURL"] as? String, "http://example.com/avatar.png")
            XCTAssertEqual(dict["text"] as? String, "Family and friends.")

            // createdAt should be a Firestore Timestamp with the same date
            let ts = dict["createdAt"] as? Timestamp
            XCTAssertNotNil(ts)
            XCTAssertEqual(ts?.dateValue(), createdAt)

            // recipients should round-trip exactly
            let rec = dict["recipients"] as? [String]
            XCTAssertEqual(rec, ["r1", "r2", "r3"])

            // media sub-dictionary: imageURL and audioURL as NSNull
            let media = dict["media"] as? [String: Any]
            XCTAssertNotNil(media)
            XCTAssertTrue(media?["imageURL"] is NSNull)
            XCTAssertTrue(media?["audioURL"] is NSNull)

            // reaction sub-dictionary: type, createdAt, updatedAt all NSNull
            let reaction = dict["reaction"] as? [String: Any]
            XCTAssertNotNil(reaction)
            XCTAssertTrue(reaction?["type"] is NSNull)
            XCTAssertTrue(reaction?["createdAt"] is NSNull)
            XCTAssertTrue(reaction?["updatedAt"] is NSNull)
        }

        func testAnswerMapper_toDictHandlesNilPhotoURL() {
            let answer = Answer(
                answerId: "ans_nil_photo",
                promptId: "prompt_3",
                promptText: "Test nil photo",
                authorUid: "author_3",
                name: "NoPhoto",
                photoURL: nil,
                text: "Text",
                createdAt: Date(),
                recipients: []
            )

            let dict = AnswerMapper.toDict(answer)

            // photoURL is stored via `as Any`, so the key should exist but be nil
            XCTAssertTrue(dict.keys.contains("photoURL"))
            XCTAssertNil(dict["photoURL"] as? String)
        }
}
