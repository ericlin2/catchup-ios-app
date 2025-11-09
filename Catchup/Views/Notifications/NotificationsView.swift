//
//  NotificationsView.swift
//  Catchup
//
//  Created by Nick Jitjang on 10/29/25.
//

// View/Notifications/NotificationsView.swift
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
                                .imageScale(.large)
                                .foregroundStyle(.purple)

                            VStack(alignment: .leading, spacing: 2) {
                                let fromName = (n.data["fromName"] as? String) ?? "Someone"
                                let fromUser = (n.data["fromUsername"] as? String) ?? "unknown"
                                Text("\(fromName) sent you a friend request")
                                    .font(.subheadline.weight(.semibold))
                                Text("@\(fromUser)")
                                    .font(.caption)
                                    .foregroundStyle(.secondary)
                            }

                            Spacer()

                            HStack(spacing: 16) {
                                Button {
                                    Task {
                                        await vm.accept(
                                            n,
                                            myDisplay: "Me", myUsername: "me_user",
                                            otherDisplay: (n.data["fromName"] as? String) ?? "Someone",
                                            otherUsername: (n.data["fromUsername"] as? String) ?? "unknown"
                                        )
                                    }
                                } label: {
                                    Image(systemName: "checkmark")
                                        .font(.system(size: 18, weight: .bold))
                                        .foregroundColor(.white)
                                        .frame(width: 36, height: 36)
                                        .background(Circle().fill(Color.blue))
                                }
                                .buttonStyle(.plain)

                                Button {
                                    Task { await vm.decline(n) }
                                } label: {
                                    Image(systemName: "xmark")
                                        .font(.system(size: 18, weight: .bold))
                                        .foregroundColor(.blue)
                                        .frame(width: 36, height: 36)
                                        .background(Circle().stroke(Color.blue, lineWidth: 2))
                                }
                                .buttonStyle(.plain)
                            }
                        }
                        .padding(.vertical, 4)
                    }
                }
            }
            .navigationTitle("Notifications")
            .onAppear { vm.start() }
        }
    }
}
