//
//  UserMapperTests.swift
//  Catchup
//
//  Created by Eric Lin on 11/9/25.
//
import Testing
@testable import Catchup
import FirebaseFirestore

@Suite("UserMapper")
struct UserMapperTests {

    private func sample() -> User {
        User(
            uid: "u1",
            displayName: "Alice",
            username: "alice",
            password_hash: nil,
            photoURL: "https://example.com/p.png",
            createdAt: Date(timeIntervalSince1970: 1_700_000_000),
            updatedAt: Date(timeIntervalSince1970: 1_700_100_000),
            stats: .init(answersCount: 10, friendsCount: 5, streakDays: 3),
            settings: .init(inAppNotification: true, pushEnabled: false, timezone: "UTC")
        )
    }

    @Test
    func dictFromUserContainsExpectedKeys() {
        let u = sample()
        let d = UserMapper.dict(from: u)
        #expect(d["uid"] as? String == "u1")
        #expect(d["displayName"] as? String == "Alice")
        #expect((d["stats"] as? [String: Any])?["answersCount"] as? Int == 10)
        #expect((d["settings"] as? [String: Any])?["timezone"] as? String == "UTC")
    }

    @Test
    func userFromDictParsesDefaults() throws {
        let u = sample()
        let d = UserMapper.dict(from: u)
        let parsed = try UserMapper.user(from: d, uid: "u1")
        #expect(parsed.uid == u.uid)
        #expect(parsed.displayName == u.displayName)
        #expect(parsed.settings.timezone == "UTC")
        #expect(parsed.stats.friendsCount == 5)
    }

    @Test
    func userFromDictHandlesMissingFields() throws {
        let d: [String: Any] = [:]
        let parsed = try UserMapper.user(from: d, uid: "x")
        #expect(parsed.uid == "x")
        #expect(parsed.displayName == "")
        #expect(parsed.stats.answersCount == 0)
    }
}
