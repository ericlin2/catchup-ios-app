//
//  AddFriendController.swift
//  Catchup
//
//  Created by Nick Jitjang on 12/5/25.
//

import XCTest
import FirebaseCore
import FirebaseFirestore
@testable import Catchup

@MainActor
final class AddFriendControllerTests: XCTestCase {

    override class func setUp() {
        super.setUp()
        if FirebaseApp.app() == nil {
            FirebaseApp.configure()
        }
    }

    // MARK: - init

    func testInit_setsDefaultState() {
        let controller = AddFriendController()

        XCTAssertEqual(controller.query, "")
        XCTAssertTrue(controller.results.isEmpty)
        XCTAssertTrue(controller.sending.isEmpty)
        XCTAssertTrue(controller.sentTo.isEmpty)
        XCTAssertTrue(controller.existingFriends.isEmpty)
        // loadMe() runs but with myUid == "" → early return, so no crash
    }

    // MARK: - search

    func testSearch_withEmptyQueryClearsState() async {
        let controller = AddFriendController()

        // Seed some state
        controller.query = ""
        controller.results = [
            UserLite(uid: "u1", displayName: "A", username: "a", photoURL: nil)
        ]
        controller.sentTo = ["u1"]
        controller.existingFriends = ["u2"]

        await controller.search()

        XCTAssertTrue(controller.results.isEmpty)
        XCTAssertTrue(controller.sentTo.isEmpty)
        XCTAssertTrue(controller.existingFriends.isEmpty)
    }

    func testSearch_withNonEmptyQueryMapsUserLiteFromFirestore() async throws {
        let controller = AddFriendController()
        let db = Firestore.firestore()

        // Create a super-unique username so our test user is easy to find
        let uid = "user_\(UUID().uuidString)"
        let username = "unit_test_addfriend_\(UUID().uuidString.prefix(8))"
        let displayName = "Test User"
        let photoURL = "http://example.com/photo.png"

        let userRef = db.document("users/\(uid)")

        // Seed minimal user doc with the fields AddFriendController.search() reads
        try await userRef.setData([
            "displayName": displayName,
            "username": username,
            "photoURL": photoURL,
            // other fields are irrelevant for this test
        ])

        defer {
            Task {
                try? await userRef.delete()
            }
        }

        // Use a prefix that matches only this user (very unlikely to collide)
        let prefix = String(username.prefix( min(10, username.count) ))
        controller.query = prefix

        await controller.search()

        // We might get additional docs, but we should at least find ours
        guard let found = controller.results.first(where: { $0.uid == uid }) else {
            XCTFail("Expected to find seeded user in search results")
            return
        }

        XCTAssertEqual(found.displayName, displayName)
        XCTAssertEqual(found.username, username)
        XCTAssertEqual(found.photoURL, photoURL)

        // refreshSentState() should have run, but with myUid == "" and no friendship docs,
        // so these sets should remain empty.
        XCTAssertTrue(controller.sentTo.isEmpty)
        XCTAssertTrue(controller.existingFriends.isEmpty)
    }

    // MARK: - sendRequest

    func testSendRequest_withNoCurrentUserDoesNothing() async {
        // In tests we assume there's no signed-in user; myUid will be ""
        let controller = AddFriendController()

        let target = UserLite(
            uid: "target_\(UUID().uuidString)",
            displayName: "Target",
            username: "targetuser",
            photoURL: nil
        )

        await controller.sendRequest(to: target)

        // Guard !myUid.isEmpty should fire → no state changes
        XCTAssertTrue(controller.sending.isEmpty)
    }
}
