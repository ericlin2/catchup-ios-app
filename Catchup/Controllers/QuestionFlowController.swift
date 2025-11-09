// Controller/QuestionFlowController.swift
import Foundation
import FirebaseAuth
import Combine

@MainActor
final class QuestionFlowController: ObservableObject {
    // UI state
    @Published var isLoading = false
    @Published var error: String?
    @Published var selectedCategory: QuestionCategory?
    @Published var questionText: String = ""
    @Published var answerDraft: String = ""
    @Published var selectedRecipientUids: Set<String> = []

    // Services / repos (lazy avoids main-actor init warning)
    private lazy var promptService: PromptServiceType = MockPromptService()
    private lazy var usersRepo = UsersRepository()
    private lazy var answersRepo = AnswersRepository()
    private lazy var notifsRepo = NotificationsRepository()
    private lazy var friendsRepo = FriendsRepository()

    private var uid: String { Auth.auth().currentUser?.uid ?? "" }

    // Generate a question for the chosen category
    func loadQuestion(for category: QuestionCategory) async {
        isLoading = true; error = nil
        selectedCategory = category
        do {
            let q = try await promptService.generateQuestion(for: category)
            questionText = q
        } catch {
            self.error = error.localizedDescription
        }
        isLoading = false
    }

    // Save the answer, then notify selected friends
    func submitAnswer() async {
        guard !uid.isEmpty else { error = "Not signed in"; return }
        guard !questionText.isEmpty else { error = "No question"; return }

        isLoading = true; defer { isLoading = false }
        do {
            let me = try await usersRepo.get(uid: uid)
            let categoryRaw = selectedCategory?.rawValue   // NEW

            let answerId = try await answersRepo.createAnswer(
                promptText: questionText,
                category: categoryRaw,                     // NEW
                author: me,
                text: answerDraft,
                recipients: Array(selectedRecipientUids)
            )

            for rid in selectedRecipientUids {
                try await notifsRepo.notifyAnswerShared(from: me, to: rid, answerId: answerId)
            }
            answerDraft = ""
            selectedRecipientUids.removeAll()
        } catch {
            self.error = error.localizedDescription
        }
    }


}
