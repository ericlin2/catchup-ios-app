//
//  QuestionCompose.swift
//  Catchup
//
//  Created by Intat Tochirakul on 8/11/2568 BE.
//

// View/Home/QuestionComposeView.swift
import SwiftUI
import FirebaseAuth

struct QuestionComposeView: View {
    @ObservedObject var flow: QuestionFlowController
    @State private var showFriends = false

    var body: some View {
        VStack(spacing: 16) {
            // Question
            VStack(alignment: .leading, spacing: 8) {
                Text("Question").font(.headline)
                Text(flow.questionText)
                    .font(.title3.weight(.semibold))
                    .padding()
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .background(RoundedRectangle(cornerRadius: 12).fill(Color.gray.opacity(0.15)))
            }

            // Answer
            VStack(alignment: .leading, spacing: 8) {
                Text("Your Answer").font(.headline)
                TextEditor(text: $flow.answerDraft)     // <-- was answerText
                    .frame(minHeight: 140)
                    .padding(10)
                    .background(RoundedRectangle(cornerRadius: 12).fill(Color.gray.opacity(0.12)))
            }

            // Friends
            VStack(alignment: .leading, spacing: 8) {
                HStack {
                    Text("Send to Friends").font(.headline)
                    Spacer()
                    Button("Select") { showFriends = true }
                }
                if !flow.selectedRecipientUids.isEmpty {   // <-- was selectedFriendIds
                    Text("\(flow.selectedRecipientUids.count) selected")
                        .font(.subheadline)
                        .foregroundStyle(.secondary)
                }
            }

            Spacer()

            Button {
                Task { await flow.submitAnswer() }         // <-- was sendAnswer()
            } label: {
                Text("Send")
                    .font(.headline)
                    .frame(maxWidth: .infinity, minHeight: 48)
            }
            .buttonStyle(.borderedProminent)
            .disabled(
                flow.answerDraft.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty ||
                flow.selectedRecipientUids.isEmpty ||
                flow.isLoading
            )
        }
        .padding()
        .navigationTitle("Compose")
        .sheet(isPresented: $showFriends) {
            FriendMultiPickerSheet(selected: $flow.selectedRecipientUids)  // <-- binding name
        }
        .overlay {
            if flow.isLoading { ProgressView().controlSize(.large) }
        }
        .alert("Error", isPresented: .constant(flow.error != nil), actions: {
            Button("OK") { flow.error = nil }
        }, message: { Text(flow.error ?? "") })
    }
}

