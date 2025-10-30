//
//  NotificationsView.swift
//  Catchup
//
//  Created by Nick Jitjang on 10/29/25.
//

import SwiftUI

struct NotificationsView: View {
    @StateObject private var vm = NotificationsController()

    var body: some View {
        NavigationStack {
            List {
                Section("Friend Requests") {
                    ForEach(vm.incoming) { n in
                        HStack {
                            Image(systemName: "person.crop.circle.badge.plus")
                                .imageScale(.large).foregroundStyle(.purple)
                            VStack(alignment: .leading, spacing: 2) {
                                let fromName = (n.data["fromName"] as? String) ?? "Someone"
                                let fromUser = (n.data["fromUsername"] as? String) ?? "unknown"
                                Text("\(fromName) sent you a friend request").font(.subheadline.weight(.semibold))
                                Text("@\(fromUser)").font(.caption).foregroundStyle(.secondary)
                            }
                            Spacer()
                            HStack(spacing: 8) {
                                Button("Accept") {
                                    Task {
                                        // replace placeholders with your actual current/other display/usernames
                                        await vm.accept(n,
                                                        myDisplay: "Me", myUsername: "me_user",
                                                        otherDisplay: (n.data["fromName"] as? String) ?? "Someone",
                                                        otherUsername: (n.data["fromUsername"] as? String) ?? "unknown")
                                    }
                                }
                                .buttonStyle(.borderedProminent)

                                Button("Decline") {
                                    Task { await vm.decline(n) }
                                }
                                .buttonStyle(.bordered)
                            }
                        }
                    }
                }
            }
            .navigationTitle("Notifications")
            .onAppear { vm.start() }
        }
    }
}
