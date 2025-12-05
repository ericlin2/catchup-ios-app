//
//  NotificiationControllerTests.swift
//  Catchup
//
//  Created by Nick Jitjang on 12/5/25.
//
//
//  NotificiationControllerTests.swift
//  Catchup
//
//  Created by Nick Jitjang on 12/5/25.
//
//
//  NotificationsControllerTests.swift
//  CatchupTests
//
//  Created by Nick Jitjang on 12/5/25.
//

import XCTest
import FirebaseCore
import FirebaseFirestore
import FirebaseAuth
@testable import Catchup

@MainActor
final class NotificationsControllerTests: XCTestCase {

    override class func setUp() {
        super.setUp()
        if FirebaseApp.app() == nil {
            FirebaseApp.configure()
        }
    }

    // MARK: - accept / decline early-return

    /// accept(_:) should early-return when data["fromUid"] is missing,
    /// so incoming remains unchanged.
    func testAccept_withMissingFromUidDoesNotModifyIncoming() async {
        let controller = NotificationsController()

        let n = AppNotificationLite(
            id: "n1",
            recipientUid: "r1",
            type: "friendRequest",
            data: [:],  // <- no fromUid
            read: false,
            createdAt: Date()
        )
        controller.incoming = [n]

        await controller.accept(
            n,
            myDisplay: "Me",
            myUsername: "me",
            otherDisplay: "Other",
            otherUsername: "other"
        )

        XCTAssertEqual(controller.incoming.count, 1)
        XCTAssertEqual(controller.incoming.first?.id, "n1")
    }

    /// decline(_:) should early-return when data["fromUid"] is missing.
    func testDecline_withMissingFromUidDoesNotModifyIncoming() async {
        let controller = NotificationsController()

        let n = AppNotificationLite(
            id: "n2",
            recipientUid: "r1",
            type: "friendRequest",
            data: [:],  // <- no fromUid
            read: false,
            createdAt: Date()
        )
        controller.incoming = [n]

        await controller.decline(n)

        XCTAssertEqual(controller.incoming.count, 1)
        XCTAssertEqual(controller.incoming.first?.id, "n2")
    }

    // MARK: - markAllAnswerSharedRead

    /// When there are no answerShared notifications, markAllAnswerSharedRead()
    /// should return early and not touch incoming.
    func testMarkAllAnswerSharedRead_withNoAnswerSharedDoesNothing() async {
        let controller = NotificationsController()

        let n1 = AppNotificationLite(
            id: "n1",
            recipientUid: "r1",
            type: "friendRequest",
            data: ["fromUid": "u1"],
            read: false,
            createdAt: Date()
        )
        let n2 = AppNotificationLite(
            id: "n2",
            recipientUid: "r1",
            type: "friendRequest",
            data: ["fromUid": "u2"],
            read: false,
            createdAt: Date()
        )
        controller.incoming = [n1, n2]

        await controller.markAllAnswerSharedRead()

        // No "answerShared" types, so incoming should remain unchanged
        XCTAssertEqual(controller.incoming.map(\.id).sorted(), ["n1", "n2"])
    }

    /// When there ARE answerShared notifications, markAllAnswerSharedRead()
    /// should remove them from incoming (regardless of markRead success on Firestore).
    func testMarkAllAnswerSharedRead_removesAnswerSharedFromIncoming() async {
        let controller = NotificationsController()

        let answer1 = AppNotificationLite(
            id: "a1",
            recipientUid: "r1",
            type: "answerShared",
            data: ["answerId": "ans1"],
            read: false,
            createdAt: Date()
        )
        let answer2 = AppNotificationLite(
            id: "a2",
            recipientUid: "r1",
            type: "answerShared",
            data: ["answerId": "ans2"],
            read: false,
            createdAt: Date()
        )
        let friendReq = AppNotificationLite(
            id: "f1",
            recipientUid: "r1",
            type: "friendRequest",
            data: ["fromUid": "u1"],
            read: false,
            createdAt: Date()
        )

        controller.incoming = [answer1, answer2, friendReq]

        await controller.markAllAnswerSharedRead()

        // Only the friendRequest should remain
        XCTAssertEqual(controller.incoming.count, 1)
        XCTAssertEqual(controller.incoming.first?.id, "f1")
        XCTAssertEqual(controller.incoming.first?.type, "friendRequest")
    }

    // MARK: - markRead(_:)

    /// If repo.markRead throws (e.g. notification doc doesn't exist),
    /// controller should catch the error and NOT remove the item locally.
    func testMarkRead_onErrorDoesNotRemoveNotification() async {
        let controller = NotificationsController()

        let randomId = "nonexistent_\(UUID().uuidString)"
        let n = AppNotificationLite(
            id: randomId,
            recipientUid: "r1",
            type: "answerShared",
            data: ["answerId": "ansX"],
            read: false,
            createdAt: Date()
        )
        controller.incoming = [n]

        // Ensure no doc with this id exists in Firestore
        let db = Firestore.firestore()
        try? await db.collection("notifications").document(randomId).delete()

        await controller.markRead(n)

        // Because repo.markRead likely threw, controller should NOT have removed `n`.
        XCTAssertEqual(controller.incoming.count, 1)
        XCTAssertEqual(controller.incoming.first?.id, randomId)
    }
}
