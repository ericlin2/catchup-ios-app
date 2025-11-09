//
//  FriendsRepositoryPureTests.swift
//  Catchup
//
//  Created by Eric Lin on 11/9/25.
//
import Testing
@testable import Catchup

@Suite("FriendsRepository helpers")
struct FriendsRepositoryPureTests {
    @Test
    func pairIdIsOrderIndependentAndStable() {
        let repo = FriendsRepository()
        let a = "u1", b = "u2"
        let ab = repo.pairId(a, b)
        let ba = repo.pairId(b, a)
        #expect(ab == ba)
        #expect(ab.contains("u1"))
        #expect(ab.contains("u2"))
    }
}
