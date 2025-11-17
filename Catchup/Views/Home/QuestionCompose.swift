// View/Home/QuestionComposeView.swift
import SwiftUI
import FirebaseAuth

struct QuestionComposeView: View {
    @ObservedObject var flow: QuestionFlowController
    @State private var showFriends = false

    // MARK: - CATEGORY COLOR
    private func colorForCategory(_ category: String?) -> Color {
        switch category?.lowercased() {
        case let c? where c.contains("self reflection"):
            return Color("CU.Orange")
        case let c? where c.contains("memories"):
            return Color("CU.Indigo")
        case let c? where c.contains("relationships"):
            return Color("CU.Pink")
        case let c? where c.contains("would you rather"):
            return Color("CU.Green")
        case let c? where c.contains("goals"):
            return Color("CU.Red")
        case let c? where c.contains("gratitude"):
            return Color("CU.Yellow")
        default:
            return Color.gray.opacity(0.3)
        }
    }

    var body: some View {
        ScrollView {
            VStack(spacing: 24) {
                // MARK: - QUESTION CATEGORY
                if !flow.categoryDisplayName.isEmpty {
                    Text(flow.categoryDisplayName)
                        .font(.caption.weight(.semibold))
                        .foregroundStyle(.white)
                        .padding(.horizontal, 12)
                        .padding(.vertical, 6)
                        .background(
                            Capsule()
                                .fill(colorForCategory(flow.categoryDisplayName))
                        )
                        .frame(maxWidth: .infinity, alignment: .leading)
                        .padding(.top, 4)
                }

                // MARK: - QUESTION CARD
                VStack(alignment: .leading, spacing: 10) {
                    Text("Question")
                        .font(.subheadline.weight(.semibold))
                        .foregroundStyle(.secondary)

                    Text(flow.questionText)
                        .font(.title3.weight(.semibold))
                        .frame(maxWidth: .infinity, alignment: .leading)
                        .padding()
                        .background(
                            RoundedRectangle(cornerRadius: 18)
                                .fill(colorForCategory(flow.categoryDisplayName).opacity(0.75))
                        )
                }

                // MARK: - ANSWER FIELD
                VStack(alignment: .leading, spacing: 10) {
                    Text("Your Answer")
                        .font(.subheadline.weight(.semibold))

                    ZStack(alignment: .topLeading) {
                        RoundedRectangle(cornerRadius: 18)
                            .fill(Color.gray.opacity(0.10))

                        TextEditor(text: $flow.answerDraft)
                            .frame(minHeight: 140)
                            .padding(12)
                            .scrollContentBackground(.hidden)

                        if flow.answerDraft.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty {
                            Text("Type your answer here…")
                                .foregroundStyle(.secondary)
                                .padding(.horizontal, 20)
                                .padding(.vertical, 20)
                        }
                    }
                }

                // MARK: - FRIENDS PICKER
                VStack(alignment: .leading, spacing: 8) {
                    HStack {
                        Text("Send to Friends")
                            .font(.subheadline.weight(.semibold))
                        Spacer()
                        Button {
                            showFriends = true
                        } label: {
                            HStack(spacing: 6) {
                                Image(systemName: "person.2.fill")
                                Text("Select")
                            }
                            .font(.subheadline.weight(.semibold))
                        }
                    }

                    if !flow.selectedRecipientUids.isEmpty {
                        Text("\(flow.selectedRecipientUids.count) selected")
                            .font(.caption)
                            .foregroundStyle(.secondary)
                    }
                }

                // MARK: - SEND BUTTON
                Button {
                    Task { await flow.submitAnswer() }
                } label: {
                    Text("Send to your friends!")
                        .font(.headline)
                        .frame(maxWidth: .infinity, minHeight: 50)
                }
                .buttonStyle(.borderedProminent)
                .tint(colorForCategory(flow.selectedCategory?.rawValue))   // ← MATCH CATEGORY COLOR
                .controlSize(.large)
                .clipShape(RoundedRectangle(cornerRadius: 14))
                .disabled(
                    flow.answerDraft.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty ||
                    flow.selectedRecipientUids.isEmpty ||
                    flow.isLoading
                )

                Spacer(minLength: 60) // space above floating tab bar
            }
            .padding(.horizontal, 20)
            .padding(.top, 16)
            .padding(.bottom, 140) // extra so Send button is reachable
        }
        .navigationTitle("Share your thoughts!")
        .navigationBarTitleDisplayMode(.inline)
        .sheet(isPresented: $showFriends) {
            FriendMultiPickerSheet(selected: $flow.selectedRecipientUids)
        }
        .overlay {
            if flow.isLoading {
                ZStack {
                    Color.black.opacity(0.12).ignoresSafeArea()
                    ProgressView().controlSize(.large)
                }
            }
        }
        .alert("Error", isPresented: .constant(flow.error != nil)) {
            Button("OK") { flow.error = nil }
        } message: {
            Text(flow.error ?? "")
        }
    }
}
