//
//  NotificationsRepositoryTests.swift
//  CatchupTests
//
//  Created by Nick Jitjang on 12/5/25.
//

import XCTest
import FirebaseCore
import FirebaseFirestore
@testable import Catchup

final class NotificationsRepositoryTests: XCTestCase {

    override class func setUp() {
        super.setUp()
        if FirebaseApp.app() == nil {
            FirebaseApp.configure()
        }
    }

    // MARK: - createFriendRequestNotification

    func testCreateFriendRequestNotification_writesExpectedPayload() async throws {
        let repo = NotificationsRepository()
        let db = Firestore.firestore()

        let recipientUid = "recipient_\(UUID().uuidString)"
        let fromUid = "sender_\(UUID().uuidString)"
        let fromName = "Sender Name"
        let fromUsername = "sender_username"

        // Act
        try await repo.createFriendRequestNotification(
            recipientUid: recipientUid,
            fromUid: fromUid,
            fromName: fromName,
            fromUsername: fromUsername
        )

        // Fetch latest notification(s) for this recipient to inspect
        let qs = db.collection("notifications")
            .whereField("recipientUid", isEqualTo: recipientUid)
            .limit(to: 1)

        let snapshot = try await qs.getDocuments()

        guard let doc = snapshot.documents.first else {
            XCTFail("Expected at least one notification for recipient")
            return
        }

        defer {
            Task {
                try? await doc.reference.delete()
            }
        }

        let data = doc.data()
        XCTAssertEqual(data["recipientUid"] as? String, recipientUid)
        XCTAssertEqual(data["type"] as? String, "friendRequest")
        XCTAssertEqual(data["read"] as? Bool, false)

        let createdAt: Timestamp? = data["createdAt"] as? Timestamp
        XCTAssertNotNil(createdAt)

        let payloadData = data["data"] as? [String: Any]
        XCTAssertNotNil(payloadData)
        XCTAssertEqual(payloadData?["fromUid"] as? String, fromUid)
        XCTAssertEqual(payloadData?["fromName"] as? String, fromName)
        XCTAssertEqual(payloadData?["fromUsername"] as? String, fromUsername)
        // answerId is stored as NSNull()
        XCTAssertTrue((payloadData?["answerId"]) is NSNull)
    }

    // MARK: - unreadFriendRequests stream

    func testUnreadFriendRequestsStream_includesCreatedFriendRequest() async throws {
        let repo = NotificationsRepository()
        let db = Firestore.firestore()

        let recipientUid = "recipient_\(UUID().uuidString)"
        let fromUid = "sender_\(UUID().uuidString)"

        // Create a notification using the repo method
        try await repo.createFriendRequestNotification(
            recipientUid: recipientUid,
            fromUid: fromUid,
            fromName: "Name",
            fromUsername: "username"
        )

        // We don't know the doc ID, so we'll find the newest one and clean it later
        let qs = db.collection("notifications")
            .whereField("recipientUid", isEqualTo: recipientUid)
            .whereField("type", isEqualTo: "friendRequest")
            .limit(to: 1)

        let initialSnap = try await qs.getDocuments()
        guard let createdDoc = initialSnap.documents.first else {
            XCTFail("Expected the created friendRequest notification")
            return
        }

        let createdDocId = createdDoc.documentID
        defer {
            Task {
                try? await createdDoc.reference.delete()
            }
        }

        let stream = repo.unreadFriendRequests(for: recipientUid)
        var iterator = stream.makeAsyncIterator()

        let firstBatch = try await iterator.next()
        guard let notifications = firstBatch else {
            XCTFail("Expected first batch of friendRequest notifications")
            return
        }

        XCTAssertTrue(
            notifications.contains(where: { $0.id == createdDocId }),
            "Stream should include the created friendRequest notification"
        )
    }

    // MARK: - markRead

    func testMarkRead_setsReadTrue() async throws {
        let repo = NotificationsRepository()
        let db = Firestore.firestore()

        let id = "test_notification_\(UUID().uuidString)"
        let docRef = db.collection("notifications").document(id)

        // Seed a notification with read = false
        try await docRef.setData([
            "recipientUid": "someone",
            "type": "friendRequest",
            "data": [:],
            "read": false,
            "createdAt": Timestamp(date: Date())
        ])

        defer {
            Task {
                try? await docRef.delete()
            }
        }

        // Act
        try await repo.markRead(id)

        let snap = try await docRef.getDocument()
        XCTAssertTrue(snap.exists)

        let data = snap.data()
        XCTAssertEqual(data?["read"] as? Bool, true)
    }

    // MARK: - unreadInbox stream

    func testUnreadInboxStream_includesUnreadNotification() async throws {
        let repo = NotificationsRepository()
        let db = Firestore.firestore()

        let recipientUid = "recipient_\(UUID().uuidString)"
        let id = "test_notification_\(UUID().uuidString)"
        let docRef = db.collection("notifications").document(id)

        // Seed one unread notification
        try await docRef.setData([
            "recipientUid": recipientUid,
            "type": "friendRequest",
            "data": ["fromUid": "u1"],
            "read": false,
            "createdAt": Timestamp(date: Date())
        ])

        defer {
            Task {
                try? await docRef.delete()
            }
        }

        let stream = repo.unreadInbox(for: recipientUid)
        var iterator = stream.makeAsyncIterator()

        let firstBatch = try await iterator.next()
        guard let notifications = firstBatch else {
            XCTFail("Expected first batch of inbox notifications")
            return
        }

        XCTAssertTrue(
            notifications.contains(where: { $0.id == id }),
            "Unread inbox stream should include the seeded notification"
        )
    }
    
    func testNotifyAnswerShared_writesExpectedNotificationPayload() async throws {
            let repo = NotificationsRepository()
            let db = Firestore.firestore()

            // Dummy author model (no need to exist in Firestore)
            let now = Date()
            let author = User(
                uid: "author_\(UUID().uuidString)",
                displayName: "Author Name",
                username: "author_username",
                password_hash: nil,
                photoURL: nil,
                createdAt: now,
                updatedAt: now,
                stats: .init(answersCount: 0, friendsCount: 0, streakDays: 0),
                settings: .init(inAppNotification: true, pushEnabled: true, timezone: "UTC")
            )

            let recipientUid = "recipient_\(UUID().uuidString)"
            let answerId = "answer_\(UUID().uuidString)"

            // Act: call the extension under test
            try await repo.notifyAnswerShared(from: author,
                                              to: recipientUid,
                                              answerId: answerId)

            // Fetch some notifications for this recipient and find one with type = "answerShared"
            // (avoid order(by:) so we don't need composite indexes)
            let qs = db.collection("notifications")
                .whereField("recipientUid", isEqualTo: recipientUid)
                .limit(to: 10)

            let snapshot = try await qs.getDocuments()

            guard let doc = snapshot.documents.first(where: { $0.data()["type"] as? String == "answerShared" }) else {
                XCTFail("Expected an answerShared notification for recipient \(recipientUid)")
                return
            }

            defer {
                Task {
                    try? await doc.reference.delete()
                }
            }

            let data = doc.data()

            XCTAssertEqual(data["recipientUid"] as? String, recipientUid)
            XCTAssertEqual(data["type"] as? String, "answerShared")
            XCTAssertEqual(data["read"] as? Bool, false)
            XCTAssertNotNil(data["createdAt"] as? Timestamp)

            let nested = data["data"] as? [String: Any]
            XCTAssertNotNil(nested)

            XCTAssertEqual(nested?["answerId"] as? String, answerId)
            XCTAssertEqual(nested?["fromUid"] as? String, author.uid)
            XCTAssertEqual(nested?["fromName"] as? String, author.displayName)
            XCTAssertEqual(nested?["fromUsername"] as? String, author.username)
        }
}

