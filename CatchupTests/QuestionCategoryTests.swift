//
//  QuestionCategoryTests.swift
//  Catchup
//
//  Created by Eric Lin on 11/9/25.
//
import Testing
@testable import Catchup

@Suite("QuestionCategory")
struct QuestionCategoryTests {
    @Test
    func allCasesNonEmptyAndSystemPromptNonEmpty() {
        #expect(QuestionCategory.allCases.isEmpty == false)
        for cat in QuestionCategory.allCases {
            #expect(cat.id == cat.rawValue)
            #expect(cat.systemPrompt.isEmpty == false)
        }
    }
}
