//
//  HomeController.swift
//  Catchup
//
//  Created by Nick Jitjang on 10/29/25.
//

import Foundation
import Combine

@MainActor
final class HomeController: ObservableObject {
    // “Most recent friend answer” + (optional) a few more for the pager dots
    @Published var heroAnswers: [AnswerCardVM] = []

    init() { loadMock() }        // replace with loadFromFirestore() later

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
