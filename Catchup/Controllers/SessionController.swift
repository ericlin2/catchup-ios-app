//
//  SessionController.swift
//  Catchup
//
//  Created by Nick Jitjang on 10/29/25.
//

import FirebaseAuth
import Combine

@MainActor
final class SessionController: ObservableObject {
    @Published var user: User?
    private let usersRepo: UsersRepositoryType

    init(usersRepo: UsersRepositoryType = UsersRepository()) {
        self.usersRepo = usersRepo
        Auth.auth().addStateDidChangeListener { [weak self] _, current in
            Task { @MainActor in
                guard let self = self else { return }
                if let uid = current?.uid {
                    self.user = try? await self.usersRepo.get(uid: uid)
                } else {
                    self.user = nil
                    /*comment*/
                }
            }
        }
    }
}
