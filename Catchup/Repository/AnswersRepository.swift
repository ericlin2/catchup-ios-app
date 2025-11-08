//
//  AnswersRepository.swift
//  Catchup
//
//  Created by Intat Tochirakul on 8/11/2568 BE.
//

// Repository/AnswersRepository.swift
import Foundation
import FirebaseFirestore

final class AnswersRepository {
    private let db = Firestore.firestore()

    /// Creates a plain text answer and returns its document ID.
    func createAnswer(
        promptText: String,
        author: User,
        text: String,
        recipients: [String]
    ) async throws -> String {
        let doc = db.collection("answers").document()
        let data: [String: Any] = [
            "promptText": promptText,
            "authorUid": author.uid,
            "name": author.displayName,
            "photoURL": author.photoURL as Any,
            "text": text,
            "createdAt": Timestamp(date: Date()),
            "recipients": recipients
        ]
        try await doc.setData(data)
        return doc.documentID
    }
}

