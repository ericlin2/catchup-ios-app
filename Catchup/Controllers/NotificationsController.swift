//
//  NotificationsController.swift
//  Catchup
//
//  Created by Nick Jitjang on 10/29/25.
//

import Foundation
import FirebaseAuth
import Combine

@MainActor
final class NotificationsController: ObservableObject {
    @Published var incoming: [AppNotificationLite] = []
    private let repo = NotificationsRepository()
    private let friendsRepo = FriendsRepository()

    private var uid: String { Auth.auth().currentUser?.uid ?? "" }

    func start() {
        guard !uid.isEmpty else { return }
        Task {
            for try await items in repo.unreadFriendRequests(for: uid) {
                self.incoming = items
            }
        }
    }

    func accept(_ n: AppNotificationLite,
                myDisplay: String, myUsername: String,
                otherDisplay: String, otherUsername: String) async {
        guard let otherUid = n.data["fromUid"] as? String else { return }
        let pid = friendsRepo.pairId(uid, otherUid)
        do {
            try await friendsRepo.accept(pairId: pid) // <-- use the DB-driven accept
            try await repo.markRead(n.id)
        } catch {
            print("accept error:", error.localizedDescription)
        }
    }

    func decline(_ n: AppNotificationLite) async {
        guard let otherUid = n.data["fromUid"] as? String else { return }
        let pid = friendsRepo.pairId(uid, otherUid)
        let req = FriendRequestDTO(pairId: pid, userA: "", userB: "", status: "pending", requestedBy: "", createdAt: Date())
        do {
            try await friendsRepo.declineRequest(req)
            try await repo.markRead(n.id)
        } catch {
            print("decline error:", error.localizedDescription)
        }
    }
}
