//
//  HomeController.swift
//  Catchup
//
//  Created by Nick Jitjang on 10/29/25.
//

import Foundation
import Combine
import FirebaseAuth

@MainActor
final class HomeController: ObservableObject {
    // “Most recent friend answer” + (optional) a few more for the pager dots
    @Published var heroAnswers: [AnswerCardVM] = []

    private let answersRepo = AnswersRepository()
    private var streamTask: Task<Void, Never>?

    // Start streaming real data on init (adjust limit as desired)
    init() {
        startStreaming(limit: 1)
        // For previews, you can comment the line above and uncomment loadMock()
        // loadMock()
    }

    deinit {
        streamTask?.cancel()
    }

    /// Start a real-time stream of received answers and map to lightweight hero VMs.
    func startStreaming(limit: Int = 5) {
        guard let uid = Auth.auth().currentUser?.uid, !uid.isEmpty else {
            heroAnswers = []
            return
        }

        streamTask?.cancel()
        streamTask = Task { [answersRepo] in
            do {
                for try await docs in answersRepo.receivedAnswersStream(for: uid) {
                    let top = Array(docs.prefix(limit))
                    let mapped: [AnswerCardVM] = top.map { d in
                        AnswerCardVM(
                            id: d.id,
                            promptText: d.promptText,
                            authorName: d.name.isEmpty ? "Friend" : d.name,
                            // Using a system image placeholder; update UI to load remote photos if desired.
                            avatarSystemImage: "person.crop.circle.fill",
                            createdAt: d.createdAt
                        )
                    }
                    await MainActor.run {
                        self.heroAnswers = mapped
                    }
                }
            } catch {
                // Optional: surface error to UI or keep last known items
                // print("HomeController stream error: \(error.localizedDescription)")
            }
        }
    }

    /// Stop the stream (use if you choose to control lifecycle from HomeView).
    func stopStreaming() {
        streamTask?.cancel()
        streamTask = nil
    }

    // Keep mock for previews if useful.
    func loadMock() {
        heroAnswers = [
            .init(id: "ans_001",
                  promptText: "What does happiness mean to you?",
                  authorName: "John Pork",
                  avatarSystemImage: "person.crop.circle.fill",
                  createdAt: Date()),
            .init(id: "ans_002",
                  promptText: "What are you grateful for today?",
                  authorName: "Jane",
                  avatarSystemImage: "person.circle.fill",
                  createdAt: Date().addingTimeInterval(-3600)),
            .init(id: "ans_003",
                  promptText: "What’s a belief you changed this year?",
                  authorName: "Eric",
                  avatarSystemImage: "person.crop.square.fill",
                  createdAt: Date().addingTimeInterval(-7200))
        ]
    }
}

/// Lightweight VM for the hero card (keeps View decoupled from the raw Firestore model)
struct AnswerCardVM: Identifiable, Hashable {
    let id: String
    let promptText: String
    let authorName: String
    let avatarSystemImage: String
    let createdAt: Date
}
