//
//  Homeview.swift
//  Catchup
//
//  Created by Nick Jitjang on 10/29/25.
//

// View/Home/HomeView.swift (relevant excerpt)
import SwiftUI

struct HomeView: View {
    @StateObject private var flow = QuestionFlowController()
    @State private var goCompose = false

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(spacing: 20) {

                    // your existing top banner / recent friend response here

                    // Category grid entry point
                    CategoryGrid { category in
                        Task {
                            await flow.loadQuestion(for: category)
                            if !flow.questionText.isEmpty {
                                goCompose = true
                            }
                        }
                    }
                    .padding(.horizontal, 20)
                }
                .padding(.top, 16)
            }
            .navigationTitle("Home")
            .navigationDestination(isPresented: $goCompose) {
                QuestionComposeView(flow: flow)
            }
            .overlay {
                if flow.isLoading {
                    ProgressView().controlSize(.large)
                }
            }
            .alert("Error", isPresented: .constant(flow.error != nil)) {
                Button("OK") { flow.error = nil }
            } message: {
                Text(flow.error ?? "")
            }
        }
    }
}
