//
//  Homeview.swift
//  Catchup
//
//  Created by Nick Jitjang on 10/29/25.
//

import SwiftUI
import FirebaseAuth

struct HomeView: View {
    @EnvironmentObject var session: SessionController
    @StateObject private var home = HomeController(session: SessionController())

    var body: some View {
        NavigationStack {
            List {
                Section {
                    HStack {
                        VStack(alignment: .leading) {
                            Text("CatchUp").font(.title).bold()
                            Text("Daily reflections with friends").font(.caption).foregroundStyle(.secondary)
                        }
                        Spacer()
                        Button {
                            try? FirebaseService.shared.auth.signOut()
                        } label: {
                            Image(systemName: "rectangle.portrait.and.arrow.right").imageScale(.large)
                        }
                        .accessibilityLabel("Sign out")
                    }
                    .listRowSeparator(.hidden)
                }

                // Placeholder cards (replace later with answers feed)
                Section("Today") {
                    VStack(alignment: .leading, spacing: 8) {
                        Text("Your daily prompt")
                            .font(.headline)
                        Text("What’s one belief you’ve changed this year and why?")
                            .font(.subheadline)
                            .foregroundStyle(.secondary)
                        Button("Answer now") { /* navigate to compose later */ }
                            .buttonStyle(.bordered)
                    }
                    .padding(.vertical, 4)
                }

                Section("Friends") {
                    ForEach(0..<3) { i in
                        VStack(alignment: .leading, spacing: 8) {
                            HStack {
                                Circle().frame(width: 36, height: 36)
                                VStack(alignment: .leading) {
                                    Text("Friend \(i+1)").font(.headline)
                                    Text("@username\(i+1)").font(.caption).foregroundStyle(.secondary)
                                }
                                Spacer()
                                Text("2h").font(.caption2)
                            }
                            Text("Sample answer preview…").font(.body)
                        }
                        .padding(.vertical, 4)
                    }
                }
            }
            .listStyle(.insetGrouped)
            .navigationTitle("Home")
        }
    }
}
