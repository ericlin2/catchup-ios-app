//
//  PromptServiceTests.swift
//  Catchup
//
//  Created by Eric Lin on 11/9/25.
//
import Testing
@testable import Catchup

@Suite("MockPromptService")
struct PromptServiceTests {
    @Test
    func returnsExpectedStringsPerCategory() async throws {
        let svc = MockPromptService()
        for cat in QuestionCategory.allCases {
            let q = try await svc.generateQuestion(for: cat)
            #expect(q.isEmpty == false, "Mock should return a non-empty question for \(cat.rawValue)")
        }
    }
}
