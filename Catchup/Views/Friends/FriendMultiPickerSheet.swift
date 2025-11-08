//
//  FriendMultiPickerSheet.swift
//  Catchup
//
//  Created by Intat Tochirakul on 8/11/2568 BE.
//

import SwiftUI
import FirebaseAuth

struct FriendMultiPickerSheet: View {
    @Environment(\.dismiss) private var dismiss
    @State private var friends: [FriendLite] = []
    @State private var isLoading = true
    @Binding var selected: Set<String>

    private let repo = FriendsRepository()
    private var myUid: String { Auth.auth().currentUser?.uid ?? "" }

    var body: some View {
        NavigationStack {
            Group {
                if isLoading {
                    ProgressView().controlSize(.large)
                } else if friends.isEmpty {
                    VStack(spacing: 8) {
                        Image(systemName: "person.2").font(.largeTitle)
                        Text("You have no friends yet").foregroundStyle(.secondary)
                    }.frame(maxWidth: .infinity, maxHeight: .infinity)
                } else {
                    List(friends, id: \.friendUid) { f in
                        HStack {
                            Text(f.friendUid == myUid ? "(You)" : "")
                                .font(.caption)
                                .foregroundStyle(.secondary)
                            VStack(alignment: .leading) {
                                Text(f.friendName.isEmpty ? "Friend" : f.friendName)
                                Text("@\(f.friendUsername.isEmpty ? "unknown" : f.friendUsername)")
                                    .font(.caption).foregroundStyle(.secondary)
                            }
                            Spacer()
                            let isOn = selected.contains(f.friendUid)
                            Image(systemName: isOn ? "checkmark.circle.fill" : "circle")
                                .foregroundStyle(isOn ? Color("CU.Orange") : Color.secondary)
                        }
                        .contentShape(Rectangle())
                        .onTapGesture {
                            if selected.contains(f.friendUid) { selected.remove(f.friendUid) }
                            else { selected.insert(f.friendUid) }
                        }
                    }
                }
            }
            .navigationTitle("Select Friends")
            .toolbar {
                ToolbarItem(placement: .topBarLeading) {
                    Button("Cancel") { dismiss() }
                }
                ToolbarItem(placement: .topBarTrailing) {
                    Button("Done") { dismiss() }.bold()
                }
            }
            .task {
                guard !myUid.isEmpty else { isLoading = false; return }
                do {
                    // one-time fetch is fine for a sheet
                    let list = try await repo.friendsOnce(for: myUid)
                    self.friends = list
                } catch {
                    self.friends = []
                }
                isLoading = false
            }
        }
    }
}
