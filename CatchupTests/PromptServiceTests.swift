//
//  PromptServiceTests.swift
//  Catchup
//
//  Created by Eric Lin on 12/3/25.
//


import XCTest
@testable import Catchup

final class PromptServiceTests: XCTestCase {

    func testMockPromptServiceReturnsNonEmpty() async throws {
        let svc = MockPromptService()
        for c in QuestionCategory.allCases {
            let q = try await svc.generateQuestion(for: c)
            XCTAssertFalse(q.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty)
        }
    }
}

