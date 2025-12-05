//
//  FriendsTest.swift
//  Catchup
//
//  Created by Nick Jitjang on 12/5/25.
//
import XCTest
import FirebaseCore
import FirebaseFirestore
import FirebaseAuth
@testable import Catchup

@MainActor
final class FriendsAndMyFriendsTests: XCTestCase {

    override class func setUp() {
        super.setUp()
        if FirebaseApp.app() == nil {
            FirebaseApp.configure()
        }
    }

    // MARK: - Helpers

    private func makeUser(uid: String,
                          displayName: String = "Nick",
                          username: String = "nick") async throws -> Catchup.User {
        let now = Date()
        let user = User(
            uid: uid,
            displayName: displayName,
            username: username,
            password_hash: nil,
            photoURL: nil,
            createdAt: now,
            updatedAt: now,
            stats: .init(answersCount: 0, friendsCount: 0, streakDays: 0),
            settings: .init(inAppNotification: true, pushEnabled: true, timezone: "UTC")
        )

        let db = Firestore.firestore()
        try await db.document("users/\(uid)").setData(UserMapper.dict(from: user), merge: true)
        return user
    }

    private func deleteDoc(path: String) async {
        let db = Firestore.firestore()
        try? await db.document(path).delete()
    }

    // MARK: - FriendsRepository basic tests

    func testSendRequestAndExistingRequest() async throws {
        let repo = FriendsRepository()
        let db = Firestore.firestore()

        let a = "user_\(UUID().uuidString)"
        let b = "user_\(UUID().uuidString)"
        let pid = repo.pairId(a, b)

        defer { Task { await self.deleteDoc(path: "friendships/\(pid)") } }

        let dto = try await repo.sendRequest(from: a, to: b)

        XCTAssertEqual(dto.pairId, pid)
        XCTAssertEqual(dto.userA, a)
        XCTAssertEqual(dto.userB, b)
        XCTAssertEqual(dto.status, "pending")

        let snap = try await db.document("friendships/\(pid)").getDocument()
        XCTAssertTrue(snap.exists)
        let data = snap.data()
        XCTAssertEqual(data?["userA"] as? String, a)
        XCTAssertEqual(data?["userB"] as? String, b)
        XCTAssertEqual(data?["status"] as? String, "pending")

        let existing = try await repo.existingRequestBetween(a, b)
        XCTAssertNotNil(existing)
        XCTAssertEqual(existing?.pairId, pid)
    }

    func testAcceptWritesEdgesAndUpdatesStatus() async throws {
        let repo = FriendsRepository()
        let db = Firestore.firestore()

        let a = "user_\(UUID().uuidString)"
        let b = "user_\(UUID().uuidString)"
        let pid = repo.pairId(a, b)

        let pairRef = db.collection("friendships").document(pid)
        try await pairRef.setData([
            "userA": a,
            "userB": b,
            "status": "pending",
            "requestedBy": a,
            "createdAt": Timestamp(date: Date())
        ])

        let aEdgeRef = db.document("users/\(a)/friends/\(b)")
        let bEdgeRef = db.document("users/\(b)/friends/\(a)")

        defer {
            Task {
                try? await aEdgeRef.delete()
                try? await bEdgeRef.delete()
                try? await pairRef.delete()
            }
        }

        try await repo.accept(pairId: pid)

        let pairSnap = try await pairRef.getDocument()
        XCTAssertEqual(pairSnap.data()?["status"] as? String, "accepted")

        let aEdge = try await aEdgeRef.getDocument()
        let bEdge = try await bEdgeRef.getDocument()

        XCTAssertTrue(aEdge.exists)
        XCTAssertTrue(bEdge.exists)

        XCTAssertEqual(aEdge.data()?["friendUid"] as? String, b)
        XCTAssertEqual(bEdge.data()?["friendUid"] as? String, a)
        XCTAssertEqual(aEdge.data()?["sourcePairId"] as? String, pid)
        XCTAssertEqual(bEdge.data()?["sourcePairId"] as? String, pid)
    }

    func testDeclineRequestUpdatesStatus() async throws {
        let repo = FriendsRepository()
        let db = Firestore.firestore()

        let a = "user_\(UUID().uuidString)"
        let b = "user_\(UUID().uuidString)"
        let pid = repo.pairId(a, b)

        let pairRef = db.collection("friendships").document(pid)
        try await pairRef.setData([
            "userA": a,
            "userB": b,
            "status": "pending",
            "requestedBy": a,
            "createdAt": Timestamp(date: Date())
        ])

        defer { Task { try? await pairRef.delete() } }

        let req = FriendRequestDTO(
            pairId: pid,
            userA: a,
            userB: b,
            status: "pending",
            requestedBy: a,
            createdAt: Date()
        )

        try await repo.declineRequest(req)

        let snap = try await pairRef.getDocument()
        XCTAssertEqual(snap.data()?["status"] as? String, "declined")
    }

    func testPendingIncomingStream_includesPendingForUser() async throws {
        let repo = FriendsRepository()
        let db = Firestore.firestore()

        let a = "user_\(UUID().uuidString)"
        let b = "user_\(UUID().uuidString)"
        let pid = repo.pairId(a, b)

        let pairRef = db.collection("friendships").document(pid)
        try await pairRef.setData([
            "userA": a,
            "userB": b,              // recipient
            "status": "pending",
            "requestedBy": a,
            "createdAt": Timestamp(date: Date())
        ])

        defer { Task { try? await pairRef.delete() } }

        let stream = repo.pendingIncoming(for: b)
        var iterator = stream.makeAsyncIterator()

        let firstBatch = try await iterator.next()
        guard let list = firstBatch else {
            XCTFail("Expected at least one batch of pending requests")
            return
        }

        XCTAssertTrue(list.contains(where: { $0.pairId == pid }))
    }

    // MARK: - UsersRepository.getMany

    func testGetManyReturnsUsersMap() async throws {
        let usersRepo = UsersRepository()
        let u1 = "user_\(UUID().uuidString)"
        let u2 = "user_\(UUID().uuidString)"

        defer {
            Task {
                await self.deleteDoc(path: "users/\(u1)")
                await self.deleteDoc(path: "users/\(u2)")
            }
        }

        _ = try await makeUser(uid: u1, displayName: "User One", username: "u1")
        _ = try await makeUser(uid: u2, displayName: "User Two", username: "u2")

        let map = try await usersRepo.getMany(uids: [u1, u2])

        XCTAssertEqual(map[u1]?.displayName, "User One")
        XCTAssertEqual(map[u2]?.displayName, "User Two")
    }

    func testGetManyWithEmptyInputReturnsEmpty() async throws {
        let usersRepo = UsersRepository()
        let map = try await usersRepo.getMany(uids: [])
        XCTAssertTrue(map.isEmpty)
    }

    // MARK: - MyFriendsController



    func testLoadProfilesBuildsFriendRowVMs() async throws {
        let controller = MyFriendsController()
        let db = Firestore.firestore()

        let uid1 = "user_\(UUID().uuidString)"
        let uidMissing = "missing_\(UUID().uuidString)"

        defer {
            Task {
                await self.deleteDoc(path: "users/\(uid1)")
            }
        }

        _ = try await makeUser(uid: uid1, displayName: "Alice", username: "alice")

        let since1 = Date(timeIntervalSince1970: 1000)
        let since2 = Date(timeIntervalSince1970: 2000) // newer

        let edges: [FriendLite] = [
            FriendLite(
                friendUid: uid1,
                friendName: "ignored",
                friendUsername: "ignored",
                since: since1,
                sourcePairId: "p1",
                streaks: 3
            ),
            FriendLite(
                friendUid: uidMissing,
                friendName: "",
                friendUsername: "",
                since: since2,
                sourcePairId: "p2",
                streaks: 5
            )
        ]

        await controller.loadProfiles(for: edges)

        XCTAssertEqual(controller.friends.count, 2)

        // Sorted by since descending, so uidMissing (since2) should come first
        XCTAssertEqual(controller.friends[0].uid, uidMissing)
        XCTAssertEqual(controller.friends[1].uid, uid1)

        let row1 = controller.friends.first { $0.uid == uid1 }!
        XCTAssertEqual(row1.displayName, "Alice")
        XCTAssertEqual(row1.username, "alice")
        XCTAssertEqual(row1.streaks, 3)
        XCTAssertEqual(row1.since, since1)

        let row2 = controller.friends.first { $0.uid == uidMissing }!
        XCTAssertEqual(row2.displayName, "Friend")   // fallback
        XCTAssertEqual(row2.username, "unknown")     // fallback
        XCTAssertEqual(row2.streaks, 5)
        XCTAssertEqual(row2.since, since2)

        // silence "unused variable" warnings
        _ = db
    }

    func testLoadProfilesIndividuallyBuildsRows() async throws {
        let controller = MyFriendsController()

        let uid1 = "user_\(UUID().uuidString)"
        let uidMissing = "missing_\(UUID().uuidString)"

        defer {
            Task {
                await self.deleteDoc(path: "users/\(uid1)")
            }
        }

        _ = try await makeUser(uid: uid1, displayName: "Bob", username: "bob")

        let since1 = Date(timeIntervalSince1970: 3000)
        let since2 = Date(timeIntervalSince1970: 4000)

        let edges: [FriendLite] = [
            FriendLite(
                friendUid: uid1,
                friendName: "ignored",
                friendUsername: "ignored",
                since: since1,
                sourcePairId: "p1",
                streaks: 2
            ),
            FriendLite(
                friendUid: uidMissing,
                friendName: "",
                friendUsername: "",
                since: since2,
                sourcePairId: "p2",
                streaks: 7
            )
        ]

        await controller.loadProfilesIndividually(for: edges)

        XCTAssertEqual(controller.friends.count, 2)

        // Sorted by since descending: uidMissing first
        XCTAssertEqual(controller.friends[0].uid, uidMissing)
        XCTAssertEqual(controller.friends[1].uid, uid1)

        let row1 = controller.friends.first { $0.uid == uid1 }!
        XCTAssertEqual(row1.displayName, "Bob")
        XCTAssertEqual(row1.username, "bob")
        XCTAssertEqual(row1.streaks, 2)
        XCTAssertEqual(row1.since, since1)

        let row2 = controller.friends.first { $0.uid == uidMissing }!
        XCTAssertEqual(row2.displayName, "Friend")
        XCTAssertEqual(row2.username, "unknown")
        XCTAssertEqual(row2.streaks, 7)
        XCTAssertEqual(row2.since, since2)
    }
    // Helper to clean up all friends under a user
        private func deleteAllFriends(for uid: String) async {
            let db = Firestore.firestore()
            let coll = db.collection("users").document(uid).collection("friends")
            do {
                let snap = try await coll.getDocuments()
                for doc in snap.documents {
                    try await doc.reference.delete()
                }
            } catch {
                // best-effort cleanup
            }
        }

        // MARK: - friendsOnce

        func testFriendsOnceReturnsMappedFriendsSortedBySince() async throws {
            let repo = FriendsRepository()
            let db = Firestore.firestore()

            let uid = "user_\(UUID().uuidString)"
            let friendsColl = db.collection("users").document(uid).collection("friends")

            // Seed two friends with different "since" timestamps
            let sinceOld = Timestamp(date: Date(timeIntervalSince1970: 1_000))
            let sinceNew = Timestamp(date: Date(timeIntervalSince1970: 2_000))

            let f1Ref = friendsColl.document("friend1")
            let f2Ref = friendsColl.document("friend2")

            try await f1Ref.setData([
                "friendUid": "friend1",
                "friendName": "Alice",
                "friendUsername": "alice",
                "since": sinceOld,
                "sourcePairId": "pair1",
                "streaks": 3
            ])

            try await f2Ref.setData([
                "friendUid": "friend2",
                "friendName": "Bob",
                "friendUsername": "bob",
                "since": sinceNew,
                "sourcePairId": "pair2",
                "streaks": 5
            ])

            defer {
                Task {
                    await self.deleteAllFriends(for: uid)
                }
            }

            // Act
            let list = try await repo.friendsOnce(for: uid)

            // Should have 2 entries
            XCTAssertEqual(list.count, 2)

            // Ordered by since descending → friend2 first, then friend1
            XCTAssertEqual(list[0].friendUid, "friend2")
            XCTAssertEqual(list[0].friendName, "Bob")
            XCTAssertEqual(list[0].friendUsername, "bob")
            XCTAssertEqual(list[0].sourcePairId, "pair2")
            XCTAssertEqual(list[0].streaks, 5)

            XCTAssertEqual(list[1].friendUid, "friend1")
            XCTAssertEqual(list[1].friendName, "Alice")
            XCTAssertEqual(list[1].friendUsername, "alice")
            XCTAssertEqual(list[1].sourcePairId, "pair1")
            XCTAssertEqual(list[1].streaks, 3)
        }

        // MARK: - friendsStream

        func testFriendsStreamEmitsSeededFriends() async throws {
            let repo = FriendsRepository()
            let db = Firestore.firestore()

            let uid = "user_\(UUID().uuidString)"
            let friendsColl = db.collection("users").document(uid).collection("friends")

            // Seed a single friend
            let sinceTs = Timestamp(date: Date())
            let friendRef = friendsColl.document("friendA")

            try await friendRef.setData([
                "friendUid": "friendA",
                "friendName": "Charlie",
                "friendUsername": "charlie",
                "since": sinceTs,
                "sourcePairId": "pairA",
                "streaks": 10
            ])

            defer {
                Task {
                    await self.deleteAllFriends(for: uid)
                }
            }

            let stream = repo.friendsStream(for: uid)
            var iterator = stream.makeAsyncIterator()

            // First emission should contain our seeded friend
            let firstBatch = try await iterator.next()
            guard let list = firstBatch else {
                XCTFail("Expected at least one batch from friendsStream")
                return
            }

            XCTAssertEqual(list.count, 1)
            let f = list[0]
            XCTAssertEqual(f.friendUid, "friendA")
            XCTAssertEqual(f.friendName, "Charlie")
            XCTAssertEqual(f.friendUsername, "charlie")
            XCTAssertEqual(f.sourcePairId, "pairA")
            XCTAssertEqual(f.streaks, 10)
        }
    
        func testFriendLite_idMatchesFriendUid() {
            let since = Date(timeIntervalSince1970: 1_700_000_000)
            let model = FriendLite(
                friendUid: "friend_123",
                friendName: "Alice",
                friendUsername: "alice",
                since: since,
                sourcePairId: "pair_1",
                streaks: 7
            )

            XCTAssertEqual(model.id, "friend_123")
            XCTAssertEqual(model.friendName, "Alice")
            XCTAssertEqual(model.friendUsername, "alice")
            XCTAssertEqual(model.sourcePairId, "pair_1")
            XCTAssertEqual(model.streaks, 7)
            XCTAssertEqual(model.since, since)
        }

        func testFriendRequestDTO_idMatchesPairIdAndFields() {
            let created = Date(timeIntervalSince1970: 1_700_000_100)
            let dto = FriendRequestDTO(
                pairId: "userA__userB",
                userA: "userA",
                userB: "userB",
                status: "pending",
                requestedBy: "userA",
                createdAt: created
            )

            XCTAssertEqual(dto.id, "userA__userB")
            XCTAssertEqual(dto.pairId, "userA__userB")
            XCTAssertEqual(dto.userA, "userA")
            XCTAssertEqual(dto.userB, "userB")
            XCTAssertEqual(dto.status, "pending")
            XCTAssertEqual(dto.requestedBy, "userA")
            XCTAssertEqual(dto.createdAt, created)
        }
    
        func testRemoveFriendshipDeletesEdgesAndMarksPairRemoved() async throws {
            let repo = FriendsRepository()
            let db = Firestore.firestore()

            let userA = "userA_\(UUID().uuidString)"
            let userB = "userB_\(UUID().uuidString)"
            let pid = repo.pairId(userA, userB)

            let pairRef = db.collection("friendships").document(pid)
            let aEdgeRef = db.document("users/\(userA)/friends/\(userB)")
            let bEdgeRef = db.document("users/\(userB)/friends/\(userA)")

            // Seed pair + edges
            try await pairRef.setData([
                "userA": userA,
                "userB": userB,
                "status": "accepted",
                "requestedBy": userA,
                "createdAt": Timestamp(date: Date())
            ])

            try await aEdgeRef.setData([
                "friendUid": userB,
                "since": Timestamp(date: Date()),
                "sourcePairId": pid,
                "streaks": 3
            ])

            try await bEdgeRef.setData([
                "friendUid": userA,
                "since": Timestamp(date: Date()),
                "sourcePairId": pid,
                "streaks": 4
            ])

            defer {
                Task {
                    try? await pairRef.delete()
                    // Edges should already be deleted by removeFriendship, but just in case:
                    try? await aEdgeRef.delete()
                    try? await bEdgeRef.delete()
                }
            }

            // Act
            try await repo.removeFriendship(between: userA, and: userB)

            // Assert: edges removed
            let aEdgeSnap = try await aEdgeRef.getDocument()
            let bEdgeSnap = try await bEdgeRef.getDocument()

            XCTAssertFalse(aEdgeSnap.exists, "Expected A->B friend edge to be deleted")
            XCTAssertFalse(bEdgeSnap.exists, "Expected B->A friend edge to be deleted")

            // Assert: pair doc marked as removed
            let pairSnap = try await pairRef.getDocument()
            XCTAssertTrue(pairSnap.exists, "Friendship pair doc should still exist")

            let data = pairSnap.data()
            XCTAssertEqual(data?["status"] as? String, "removed")

            // updatedAt should be set to a Timestamp
            XCTAssertNotNil(data?["updatedAt"] as? Timestamp)
        }
}
