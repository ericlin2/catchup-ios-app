//
//  QuestionFlowControllerTests.swift
//  Catchup
//
//  Created by Eric Lin on 11/9/25.
//
import Foundation
import Testing
@testable import Catchup

// MARK: - Test Doubles

private struct UsersRepoStub: UsersRepositoryType {
    let user: User
    func get(uid: String) async throws -> User { user }
    func createUserDoc(_ user: User) async throws {}
    func usernameExists(_ username: String) async throws -> Bool { false }
}

private struct PromptStub: PromptServiceType {
    let result: Result<String, Error>
    func generateQuestion(for category: QuestionCategory) async throws -> String {
        try result.get()
    }
}

// Make this a class so it conforms cleanly to AnswersRepositoryType without mutating requirements.
private final class AnswersRepoSpy: AnswersRepositoryType {
    private(set) var createdCalls: [(promptText: String, category: String?, author: User, text: String, recipients: [String])] = []
    let nextId: String
    init(nextId: String = "answer_123") { self.nextId = nextId }
    func createAnswer(
        promptText: String,
        category: String?,
        author: User,
        text: String,
        recipients: [String]
    ) async throws -> String {
        createdCalls.append((promptText, category, author, text, recipients))
        return nextId
    }
}

private actor NotificationsRepoSpy: NotificationsRepositoryType {
    private(set) var calls: [(from: String, to: String, answerId: String)] = []
    func notifyAnswerShared(from author: User, to recipientUid: String, answerId: String) async throws {
        calls.append((author.uid, recipientUid, answerId))
    }
}

private struct FriendsRepoStub: FriendsRepositoryType {
    func pairId(_ a: String, _ b: String) -> String { a < b ? "\(a)__\(b)" : "\(b)__\(a)" }
}

@Suite("QuestionFlowController")
struct QuestionFlowControllerTests {

    private func sampleUser(uid: String = "u_1") -> User {
        User(
            uid: uid,
            displayName: "Alice",
            username: "alice",
            password_hash: nil,
            photoURL: nil,
            createdAt: Date(),
            updatedAt: Date(),
            stats: .init(answersCount: 1, friendsCount: 2, streakDays: 3),
            settings: .init(inAppNotification: true, pushEnabled: true, timezone: "UTC")
        )
    }

    @Test("loadQuestion success updates state")
    @MainActor
    func loadQuestionSuccess() async throws {
        let sut = QuestionFlowController(
            promptService: PromptStub(result: .success("Q?")),
            usersRepo: UsersRepoStub(user: sampleUser()),
            answersRepo: AnswersRepoSpy(),
            notifsRepo: await NotificationsRepoSpy(),
            friendsRepo: FriendsRepoStub(),
            currentUserIdProvider: { "u_1" }
        )

        await sut.loadQuestion(for: .memories)

        #expect(sut.isLoading == false)
        #expect(sut.error == nil)
        #expect(sut.questionText == "Q?")
        #expect(sut.selectedCategory == .memories)
    }

    @Test("loadQuestion failure sets error")
    @MainActor
    func loadQuestionFailure() async throws {
        enum E: Error { case bad }
        let sut = QuestionFlowController(
            promptService: PromptStub(result: .failure(E.bad)),
            usersRepo: UsersRepoStub(user: sampleUser()),
            answersRepo: AnswersRepoSpy(),
            notifsRepo: await NotificationsRepoSpy(),
            friendsRepo: FriendsRepoStub(),
            currentUserIdProvider: { "u_1" }
        )

        await sut.loadQuestion(for: .goals)

        #expect(sut.isLoading == false)
        #expect(sut.questionText.isEmpty)
        #expect(sut.error?.isEmpty == false)
        #expect(sut.selectedCategory == .goals)
    }

    @Test("submitAnswer validates auth and question presence")
    @MainActor
    func submitAnswerValidation() async throws {
        // Not signed in
        let sut1 = QuestionFlowController(
            promptService: PromptStub(result: .success("Q?")),
            usersRepo: UsersRepoStub(user: sampleUser()),
            answersRepo: AnswersRepoSpy(),
            notifsRepo: await NotificationsRepoSpy(),
            friendsRepo: FriendsRepoStub(),
            currentUserIdProvider: { "" }
        )
        await sut1.submitAnswer()
        #expect(sut1.error == "Not signed in")

        // No question
        let sut2 = QuestionFlowController(
            promptService: PromptStub(result: .success("Q?")),
            usersRepo: UsersRepoStub(user: sampleUser()),
            answersRepo: AnswersRepoSpy(),
            notifsRepo: await NotificationsRepoSpy(),
            friendsRepo: FriendsRepoStub(),
            currentUserIdProvider: { "u_1" }
        )
        sut2.questionText = ""
        await sut2.submitAnswer()
        #expect(sut2.error == "No question")
    }

    @Test("submitAnswer success writes and notifies, then clears draft and recipients")
    @MainActor
    func submitAnswerSuccess() async throws {
        let answersSpy = AnswersRepoSpy(nextId: "ans_42")
        let notifsSpy = await NotificationsRepoSpy()
        let sut = QuestionFlowController(
            promptService: PromptStub(result: .success("Q?")),
            usersRepo: UsersRepoStub(user: sampleUser(uid: "u_1")),
            answersRepo: answersSpy,
            notifsRepo: notifsSpy,
            friendsRepo: FriendsRepoStub(),
            currentUserIdProvider: { "u_1" }
        )

        sut.selectedCategory = .gratitude
        sut.questionText = "Q?"
        sut.answerDraft = "My answer"
        sut.selectedRecipientUids = ["u_2", "u_3"]

        await sut.submitAnswer()

        #expect(sut.isLoading == false)
        #expect(sut.error == nil)
        #expect(sut.answerDraft.isEmpty)
        #expect(sut.selectedRecipientUids.isEmpty)

        // Verify notifications were sent twice
        let callsCount = await notifsSpy.calls.count
        #expect(callsCount == 2)
    }
}
