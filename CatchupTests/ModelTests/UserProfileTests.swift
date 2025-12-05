//
//  UserProfileTests.swift
//  Catchup
//
//  Created by Nick Jitjang on 12/5/25.
//

import XCTest
import FirebaseFirestore
@testable import Catchup

final class UsersRepositorySimpleTests: XCTestCase {

    func testDictFromUser_roundTripUser() throws {
        let created = Date(timeIntervalSince1970: 1_700_000_000)
        let updated = Date(timeIntervalSince1970: 1_700_000_100)

        let original = User(
            uid: "u123",
            displayName: "Nick",
            username: "nick",
            password_hash: "hash123",
            photoURL: "http://example.com/p.png",
            createdAt: created,
            updatedAt: updated,
            stats: .init(answersCount: 5, friendsCount: 10, streakDays: 3),
            settings: .init(inAppNotification: true, pushEnabled: false, timezone: "UTC")
        )

        let dict = UserMapper.dict(from: original)

        // Top-level primitive fields
        XCTAssertEqual(dict["uid"] as? String, "u123")
        XCTAssertEqual(dict["displayName"] as? String, "Nick")
        XCTAssertEqual(dict["username"] as? String, "nick")
        // We expect password_hash to be NSNull() in Firestore
        XCTAssertTrue(dict["password_hash"] is NSNull)
        XCTAssertEqual(dict["photoURL"] as? String, "http://example.com/p.png")

        // Timestamps
        let createdAtTs = dict["createdAt"] as? Timestamp
        let updatedAtTs = dict["updatedAt"] as? Timestamp
        let createdDate = try XCTUnwrap(createdAtTs?.dateValue(), "createdAt should be a Timestamp")
        let updatedDate = try XCTUnwrap(updatedAtTs?.dateValue(), "updatedAt should be a Timestamp")
        XCTAssertEqual(createdDate.timeIntervalSince1970, created.timeIntervalSince1970, accuracy: 1.0)
        XCTAssertEqual(updatedDate.timeIntervalSince1970, updated.timeIntervalSince1970, accuracy: 1.0)

        // Nested stats
        let stats = dict["stats"] as? [String: Any]
        XCTAssertEqual(stats?["answersCount"] as? Int, 5)
        XCTAssertEqual(stats?["friendsCount"] as? Int, 10)
        XCTAssertEqual(stats?["streakDays"] as? Int, 3)

        // Nested settings
        let settings = dict["settings"] as? [String: Any]
        XCTAssertEqual(settings?["inAppNotification"] as? Bool, true)
        XCTAssertEqual(settings?["pushEnabled"] as? Bool, false)
        XCTAssertEqual(settings?["timezone"] as? String, "UTC")

        // Now go back to a User and compare
        let roundTripped = try UserMapper.user(from: dict, uid: "u123")
        XCTAssertEqual(roundTripped.uid, original.uid)
        XCTAssertEqual(roundTripped.displayName, original.displayName)
        XCTAssertEqual(roundTripped.username, original.username)
        // password_hash is not persisted (NSNull), so it should come back as nil
        XCTAssertNil(roundTripped.password_hash)
        XCTAssertEqual(roundTripped.photoURL, original.photoURL)
        XCTAssertEqual(roundTripped.stats.answersCount, original.stats.answersCount)
        XCTAssertEqual(roundTripped.stats.friendsCount, original.stats.friendsCount)
        XCTAssertEqual(roundTripped.stats.streakDays, original.stats.streakDays)
        XCTAssertEqual(roundTripped.settings.inAppNotification, original.settings.inAppNotification)
        XCTAssertEqual(roundTripped.settings.pushEnabled, original.settings.pushEnabled)
        XCTAssertEqual(roundTripped.settings.timezone, original.settings.timezone)
    }

    func testUserFromDict_defaultsStatsAndSettingsWhenMissing() throws {
        let nowTs = Timestamp(date: Date())
        // No stats, no settings — should trigger defaults
        let data: [String: Any] = [
            "displayName": "Anon",
            "username": "anon",
            "createdAt": nowTs,
            "updatedAt": nowTs
            // stats missing
            // settings missing
        ]

        let u = try UserMapper.user(from: data, uid: "uid_missing")

        XCTAssertEqual(u.uid, "uid_missing")
        XCTAssertEqual(u.displayName, "Anon")
        XCTAssertEqual(u.username, "anon")

        // Defaults from implementation:
        XCTAssertEqual(u.stats.answersCount, 0)
        XCTAssertEqual(u.stats.friendsCount, 0)
        XCTAssertEqual(u.stats.streakDays, 0)

        // Default settings: inAppNotification & pushEnabled true, timezone = current identifier
        XCTAssertEqual(u.settings.inAppNotification, true)
        XCTAssertEqual(u.settings.pushEnabled, true)
        XCTAssertEqual(u.settings.timezone, TimeZone.current.identifier)
    }

    func testUserFromDict_usesProvidedStatsAndSettings() throws {
        let nowTs = Timestamp(date: Date())
        let data: [String: Any] = [
            "displayName": "A",
            "username": "a",
            "photoURL": "http://example.com/a.png",
            "password_hash": "should_be_read",
            "createdAt": nowTs,
            "updatedAt": nowTs,
            "stats": [
                "answersCount": 7,
                "friendsCount": 8,
                "streakDays": 9
            ],
            "settings": [
                "inAppNotification": false,
                "pushEnabled": false,
                "timezone": "Asia/Tokyo"
            ]
        ]

        let u = try UserMapper.user(from: data, uid: "uid123")

        XCTAssertEqual(u.uid, "uid123")
        XCTAssertEqual(u.displayName, "A")
        XCTAssertEqual(u.username, "a")
        XCTAssertEqual(u.photoURL, "http://example.com/a.png")
        XCTAssertEqual(u.password_hash, "should_be_read")

        XCTAssertEqual(u.stats.answersCount, 7)
        XCTAssertEqual(u.stats.friendsCount, 8)
        XCTAssertEqual(u.stats.streakDays, 9)

        XCTAssertEqual(u.settings.inAppNotification, false)
        XCTAssertEqual(u.settings.pushEnabled, false)
        XCTAssertEqual(u.settings.timezone, "Asia/Tokyo")
    }
    
    
    func testIdMatchesUid() {
        let now = Date()
        let user = User(
            uid: "u123",
            displayName: "Nick",
            username: "nick",
            password_hash: nil,
            photoURL: "http://example.com/p.png",
            createdAt: now,
            updatedAt: now,
            stats: .init(answersCount: 1, friendsCount: 2, streakDays: 3),
            settings: .init(inAppNotification: true, pushEnabled: false, timezone: "UTC")
        )

        XCTAssertEqual(user.id, user.uid)
    }

    func testCodable_roundTripPreservesFields() throws {
        let created = Date(timeIntervalSince1970: 1_700_000_000)
        let updated = Date(timeIntervalSince1970: 1_700_000_100)

        let original = User(
            uid: "u456",
            displayName: "Alice",
            username: "alice",
            password_hash: "hash123",
            photoURL: nil,
            createdAt: created,
            updatedAt: updated,
            stats: .init(answersCount: 10, friendsCount: 5, streakDays: 7),
            settings: .init(inAppNotification: false, pushEnabled: true, timezone: "Asia/Tokyo")
        )

        let encoder = JSONEncoder()
        encoder.dateEncodingStrategy = .iso8601
        let data = try encoder.encode(original)

        let decoder = JSONDecoder()
        decoder.dateDecodingStrategy = .iso8601
        let decoded = try decoder.decode(User.self, from: data)

        XCTAssertEqual(decoded.uid, original.uid)
        XCTAssertEqual(decoded.displayName, original.displayName)
        XCTAssertEqual(decoded.username, original.username)
        XCTAssertEqual(decoded.password_hash, original.password_hash)
        XCTAssertEqual(decoded.photoURL, original.photoURL)
        XCTAssertEqual(decoded.stats.answersCount, original.stats.answersCount)
        XCTAssertEqual(decoded.stats.friendsCount, original.stats.friendsCount)
        XCTAssertEqual(decoded.stats.streakDays, original.stats.streakDays)
        XCTAssertEqual(decoded.settings.inAppNotification, original.settings.inAppNotification)
        XCTAssertEqual(decoded.settings.pushEnabled, original.settings.pushEnabled)
        XCTAssertEqual(decoded.settings.timezone, original.settings.timezone)
    }

    func testCodable_usesExpectedKeys() throws {
        let user = User(
            uid: "uid-key-test",
            displayName: "Key Test",
            username: "keytest",
            password_hash: nil,
            photoURL: nil,
            createdAt: Date(timeIntervalSince1970: 0),
            updatedAt: Date(timeIntervalSince1970: 0),
            stats: .init(answersCount: 0, friendsCount: 0, streakDays: 0),
            settings: .init(inAppNotification: true, pushEnabled: true, timezone: "UTC")
        )

        let encoder = JSONEncoder()
        encoder.dateEncodingStrategy = .secondsSince1970
        let data = try encoder.encode(user)

        // Decode as JSON object to inspect keys
        let json = try JSONSerialization.jsonObject(with: data, options: []) as? [String: Any]
        XCTAssertNotNil(json)

        let keys = Set(json!.keys)
        XCTAssertTrue(keys.contains("uid"))
        XCTAssertTrue(keys.contains("displayName"))
        XCTAssertTrue(keys.contains("username"))
        XCTAssertTrue(keys.contains("createdAt"))
        XCTAssertTrue(keys.contains("updatedAt"))
        XCTAssertTrue(keys.contains("stats"))
        XCTAssertTrue(keys.contains("settings"))

        // Nested keys sanity check
        let stats = json!["stats"] as? [String: Any]
        XCTAssertEqual(stats?["answersCount"] as? Int, 0)
        XCTAssertEqual(stats?["friendsCount"] as? Int, 0)
        XCTAssertEqual(stats?["streakDays"] as? Int, 0)

        let settings = json!["settings"] as? [String: Any]
        XCTAssertEqual(settings?["inAppNotification"] as? Bool, true)
        XCTAssertEqual(settings?["pushEnabled"] as? Bool, true)
        XCTAssertEqual(settings?["timezone"] as? String, "UTC")
    }
}

