//
//  UserProfileTests.swift
//  Catchup
//
//  Created by Nick Jitjang on 12/5/25.
//

import XCTest
import FirebaseCore
import FirebaseFirestore
@testable import Catchup

final class UsersRepositoryTests: XCTestCase {

    override class func setUp() {
        super.setUp()
        if FirebaseApp.app() == nil {
            FirebaseApp.configure()
        }
    }

    func testUpdateProfile_setsAllFieldsAndTimestamp() async throws {
        let repo = UsersRepository()
        let uid = "test_user_\(UUID().uuidString)"

        // Act
        try await repo.updateProfile(
            uid: uid,
            displayName: "Nick",
            username: "nick",
            photoURL: "http://example.com/p.png"
        )

        // Assert
        let docRef = Firestore.firestore().document("users/\(uid)")
        let snapshot = try await docRef.getDocument()

        XCTAssertTrue(snapshot.exists, "User document should exist after updateProfile")

        guard let data = snapshot.data() else {
            XCTFail("Expected user document to have data")
            return
        }

        XCTAssertEqual(data["displayName"] as? String, "Nick")
        XCTAssertEqual(data["username"] as? String, "nick")
        XCTAssertEqual(data["photoURL"] as? String, "http://example.com/p.png")

        // updatedAt should be present and a Timestamp
        let updatedAt = data["updatedAt"] as? Timestamp
        XCTAssertNotNil(updatedAt, "updatedAt should be set on profile update")
    }

    func testUpdateProfile_partialUpdate_doesNotOverwriteOtherFields() async throws {
        let repo = UsersRepository()
        let uid = "test_user_\(UUID().uuidString)"
        let db = Firestore.firestore()
        let docRef = db.document("users/\(uid)")

        // Seed an initial document with a photoURL
        try await docRef.setData([
            "displayName": "Old Name",
            "username": "oldusername",
            "photoURL": "http://example.com/original.png"
        ])

        // Act: only update displayName
        try await repo.updateProfile(
            uid: uid,
            displayName: "New Name",
            username: nil,
            photoURL: nil
        )

        let snapshot = try await docRef.getDocument()
        XCTAssertTrue(snapshot.exists)

        guard let data = snapshot.data() else {
            XCTFail("Expected user document to have data after partial update")
            return
        }

        // displayName should be updated
        XCTAssertEqual(data["displayName"] as? String, "New Name")

        // username should remain unchanged
        XCTAssertEqual(data["username"] as? String, "oldusername")

        // photoURL should remain unchanged
        XCTAssertEqual(data["photoURL"] as? String, "http://example.com/original.png")

        // updatedAt should still be present
        XCTAssertNotNil(data["updatedAt"] as? Timestamp)
    }
}
