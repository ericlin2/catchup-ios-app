//
//  CatchupApp.swift
//  Catchup
//
//  Created by Nick Jitjang on 10/29/25.
//

import SwiftUI
import FirebaseCore

@main
struct CatchUpApp: App {
    @StateObject private var session = SessionController()
    @StateObject private var auth = AuthController()

    init() {
        if FirebaseApp.app() == nil { FirebaseApp.configure() }
    }

    var body: some Scene {
        WindowGroup {
            RootView()
                .environmentObject(session)
                .environmentObject(auth)
        }
    }
}

// App/RootView.swift
import SwiftUI

struct RootView: View {
    @EnvironmentObject var session: SessionController
    var body: some View {
        Group {
            if session.user == nil {
                AuthView()
            } else {
                HomeView()
            }
        }
    }
}
