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
    @Published var greeting: String = "Welcome!"
    private let session: SessionController

    init(session: SessionController) {
        self.session = session
        Task { updateGreeting() }
    }

    private func updateGreeting() {
        if let name = session.user?.displayName {
            greeting = "Hey \(name) 👋"
        } else {
            greeting = "Welcome!"
        }
    }
}
