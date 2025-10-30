import SwiftUI

struct ProfileView: View {
    @EnvironmentObject var session: SessionController
    @EnvironmentObject var auth: AuthController

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: 20) {

                    ProfileHeaderCard(
                        name: session.user?.displayName ?? "John Pork",
                        username: session.user?.username ?? "john_pork",
                        joined: joinedString(from: session.user?.createdAt)
                    )

                    VStack(spacing: 14) {
                        // Plain button row
                        ProfileRowButton(title: "Account Settings") { /* TODO */ }

                        // NavigationLink uses a NON-button row
                        NavigationLink {
                            MyFriendsView()
                        } label: {
                            ProfileRowVisual(title: "My Friends")
                        }
                        .buttonStyle(.plain)

                        ProfileRowButton(title: "App Settings") { /* TODO */ }
                        ProfileRowButton(title: "Notifications") { /* TODO */ }

                        Button(action: { auth.signOut() }) {
                            HStack {
                                Image(systemName: "rectangle.portrait.and.arrow.right")
                                Text("Sign Out").font(.headline)
                                Spacer()
                            }
                            .foregroundStyle(.white)
                            .padding()
                            .frame(maxWidth: .infinity, minHeight: 56)
                            .background(RoundedRectangle(cornerRadius: 18).fill(Color.red.opacity(0.85)))
                            .shadow(color: .black.opacity(0.06), radius: 8, y: 4)
                        }
                        .buttonStyle(.plain)
                    }
                    .padding(.horizontal, 20)

                    Spacer(minLength: 80)
                }
            }
            .navigationTitle("My Profile")
            .navigationBarTitleDisplayMode(.inline)
        }
    }

    private func joinedString(from date: Date?) -> String {
        guard let date else { return "Joined recently" }
        let f = DateFormatter(); f.dateFormat = "MMMM yyyy"
        return "Joined in \(f.string(from: date))"
    }
}

// MARK: - Components

private struct ProfileHeaderCard: View {
    let name: String; let username: String; let joined: String

    var body: some View {
        ZStack(alignment: .bottomLeading) {
            RoundedRectangle(cornerRadius: 22).fill(Color("CU.Orange"))

            VStack(alignment: .leading, spacing: 0) {
                HStack(spacing: 14) {
                    ZStack {
                        Circle().fill(.white.opacity(0.25))
                        Image(systemName: "person.circle.fill")
                            .resizable().scaledToFit()
                            .foregroundStyle(.white)
                            .padding(8)
                    }
                    .frame(width: 56, height: 56)

                    VStack(alignment: .leading, spacing: 4) {
                        Text(name).font(.title3.weight(.semibold)).foregroundStyle(.white)
                        Text("@\(username)").font(.subheadline.weight(.semibold)).foregroundStyle(.white.opacity(0.95))
                    }
                    Spacer()
                }
                .padding(.horizontal, 18)
                .padding(.top, 16)
                Spacer()
            }

            HStack(spacing: 12) {
                Spacer().frame(width: 18)
                VStack(alignment: .leading, spacing: 4) {
                    Text("@\(username)").font(.subheadline.weight(.semibold)).foregroundStyle(.white)
                    Text(joined).font(.caption).foregroundStyle(.white.opacity(0.9))
                }
                Spacer()
            }
            .padding(.vertical, 10)
            .background(
                RoundedRectangle(cornerRadius: 22).fill(Color("CU.Brown")).frame(height: 70)
            )
        }
        .frame(height: 150)
        .padding(.horizontal, 20)
        .shadow(color: .black.opacity(0.08), radius: 10, y: 6)
    }
}

// Visual row (no button)
private struct ProfileRowVisual: View {
    let title: String
    var body: some View {
        HStack {
            Text(title).font(.headline)
            Spacer()
            Image(systemName: "chevron.right")
                .font(.subheadline.weight(.semibold))
                .foregroundStyle(.secondary)
        }
        .foregroundStyle(.white)
        .padding(.horizontal, 18)
        .frame(height: 60)
        .background(RoundedRectangle(cornerRadius: 18).fill(Color.gray.opacity(0.6)))
        .shadow(color: .black.opacity(0.06), radius: 8, y: 4)
    }
}

// Button row (for actions)
private struct ProfileRowButton: View {
    let title: String; var action: () -> Void
    var body: some View {
        Button(action: action) {
            ProfileRowVisual(title: title)
        }
        .buttonStyle(.plain)
    }
}
