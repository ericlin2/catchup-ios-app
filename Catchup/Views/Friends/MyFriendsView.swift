//
//  MyFriendsView.swift
//  Catchup
//
//  Created by Nick Jitjang on 10/29/25.
//
// View/Friends/MyFriendsView.swift
import SwiftUI

struct MyFriendsView: View {
    @StateObject private var vm = MyFriendsController()

    var body: some View {
        Group {
            if vm.friends.isEmpty {
                VStack(spacing: 12) {
                    Image(systemName: "person.2")
                        .font(.system(size: 44))
                        .foregroundStyle(.secondary)
                    Text("No friends yet").foregroundStyle(.secondary)
                }
                .frame(maxWidth: .infinity, maxHeight: .infinity)
            } else {
                ScrollView {
                    LazyVStack(spacing: 16) {
                        ForEach(Array(vm.friends.enumerated()), id: \.1.id) { idx, row in
                            FriendCard(vm: row, styleIndex: idx)
                                .padding(.horizontal, 20)
                        }
                        Spacer(minLength: 80)
                    }
                    .padding(.top, 8)
                    .refreshable { await vm.refresh() }
                }
            }
        }
        .navigationTitle("My Friends")
        .navigationBarTitleDisplayMode(.inline)
        .onAppear { vm.start() }
    }
}

struct FriendCard: View {
    let vm: FriendRowVM
    let styleIndex: Int

    var body: some View {
        ZStack(alignment: .bottomLeading) {
            // 1) Background first
            RoundedRectangle(cornerRadius: 22)
                .fill(bgColor(for: styleIndex))

            // 2) Bottom band SECOND so it's BEHIND the HStack
            RoundedRectangle(cornerRadius: 22)
                .fill(overlayColor(for: styleIndex))
                .frame(height: 70)
                .alignmentGuide(.bottom) { d in d[.bottom] } // keep at bottom

            // 3) Content LAST and ABOVE
            HStack(alignment: .top, spacing: 14) {
                avatar
                VStack(alignment: .leading, spacing: 6) {
                    Text(vm.displayName.isEmpty ? "Friend" : vm.displayName)
                        .font(.headline.weight(.semibold))
                        .foregroundStyle(.white)
                    Text("@\(vm.username.isEmpty ? "unknown" : vm.username)")
                        .font(.subheadline.weight(.semibold))
                        .foregroundStyle(.white.opacity(0.95))
                    Text("Friends since \(sinceString(vm.since))")
                        .font(.caption)
                        .foregroundStyle(.white.opacity(0.9))
                }
                Spacer()
                Image(systemName: "ellipsis")
                    .rotationEffect(.degrees(90))
                    .foregroundStyle(.white.opacity(0.9))
                    .padding(8)
                    .background(Circle().fill(.white.opacity(0.15)))
            }
            .padding(.horizontal, 18)
            .padding(.top, 16)
            .zIndex(1) // <-- ensure it renders above the band
        }
        .frame(height: 150)
        .shadow(color: .black.opacity(0.08), radius: 10, y: 6)
    }


    private var avatar: some View {
        ZStack {
            Circle().fill(.white.opacity(0.25))
            if let s = vm.photoURL, let url = URL(string: s) {
                AsyncImage(url: url) { phase in
                    switch phase {
                    case .empty: ProgressView()
                    case .success(let img): img.resizable().scaledToFill()
                    case .failure: Image(systemName: "person.circle.fill").resizable().scaledToFit().foregroundStyle(.white)
                    @unknown default: EmptyView()
                    }
                }
                .clipShape(Circle())
            } else {
                Image(systemName: "person.circle.fill")
                    .resizable().scaledToFit().foregroundStyle(.white)
            }
        }
        .frame(width: 56, height: 56)
    }

    private func sinceString(_ d: Date) -> String {
        let f = DateFormatter(); f.dateFormat = "MMMM yyyy"; return f.string(from: d)
    }
    private func bgColor(for i: Int) -> Color {
        [Color("CU.Orange"),
         Color(red: 0.73, green: 0.68, blue: 0.95),
         Color(red: 0.78, green: 0.72, blue: 0.96),
         Color(red: 0.76, green: 0.71, blue: 0.95)][i % 4]
    }
    private func overlayColor(for i: Int) -> Color {
        i % 4 == 0 ? Color("CU.Brown") : Color(red: 0.54, green: 0.50, blue: 0.73)
    }
}
