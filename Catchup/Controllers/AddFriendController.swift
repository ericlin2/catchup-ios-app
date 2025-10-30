//
//  AddFriendController.swift
//  Catchup
//
//  Created by Nick Jitjang on 10/29/25.
//

import Foundation
import FirebaseAuth
import FirebaseCore
import FirebaseFirestore
import Combine

struct UserLite: Identifiable {
    var id: String { uid }
    let uid: String
    let displayName: String
    let username: String
}

@MainActor
final class AddFriendController: ObservableObject {
    @Published var query: String = ""
    @Published var results: [UserLite] = []
    @Published var sending: Set<String> = []
    @Published var sentTo: Set<String> = []

    private let usersRepo = UsersRepository()        // your existing one is fine
    private let friendsRepo = FriendsRepository()
    private let notifRepo = NotificationsRepository()

    private var myUid: String { Auth.auth().currentUser?.uid ?? "" }
    private var myDisplay: String { Auth.auth().currentUser?.displayName ?? "Someone" }
    private var myUsername: String = "unknown"       // set from Session if you have it

    init(currentUsername: String? = nil) {
        if let u = currentUsername { self.myUsername = u }
    }

    // Simple “startsWith” username search; see note below for case-insensitive
    func search() async {
        guard !query.isEmpty else { results = []; return }
        let end = query + "\u{f8ff}"
        let snap = try? await Firestore.firestore().collection("users")
            .order(by: "username")
            .start(at: [query])
            .end(at: [end])
            .limit(to: 15).getDocuments()

        results = (snap?.documents ?? []).compactMap { d in
            let v = d.data()
            guard let name = v["displayName"] as? String,
                  let uname = v["username"] as? String else { return nil }
            return UserLite(uid: d.documentID, displayName: name, username: uname)
        }
        await refreshSentState()
    }

    func refreshSentState() async {
        sentTo.removeAll()
        for u in results {
            if let req = try? await friendsRepo.existingRequestBetween(myUid, u.uid),
               req.status == "pending" { sentTo.insert(u.uid) }
        }
    }

    func sendRequest(to target: UserLite) async {
        guard myUid != target.uid else { return }
        sending.insert(target.uid); defer { sending.remove(target.uid) }
        do {
            _ = try await friendsRepo.sendRequest(from: myUid, to: target.uid)
            try await notifRepo.createFriendRequestNotification(
                recipientUid: target.uid,
                fromUid: myUid,
                fromName: myDisplay,
                fromUsername: myUsername
            )
            sentTo.insert(target.uid)
        } catch {
            print("send req error:", error.localizedDescription)
        }
    }
}
