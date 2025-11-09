//
//  HomeControllerTests.swift
//  Catchup
//
//  Created by Eric Lin on 11/9/25.
//
import Testing
@testable import Catchup

@Suite("HomeController")
struct HomeControllerTests {
    @MainActor @Test
    func loadMockPopulatesHeroAnswers() {
        let sut = HomeController()
        #expect(sut.heroAnswers.isEmpty == false)
        #expect(sut.heroAnswers.count >= 3)
        #expect(Set(sut.heroAnswers.map { $0.id }).count == sut.heroAnswers.count)
    }
}
