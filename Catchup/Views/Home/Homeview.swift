//
//  Homeview.swift
//  Catchup
//
//  Created by Nick Jitjang on 10/29/25.
//

import SwiftUI

struct HomeView: View {
    @StateObject private var controller = HomeController()

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: 20) {

                    // MARK: Feed section
                    Text("Feed")
                        .font(.title3.weight(.semibold))
                        .padding(.horizontal, 20)

                    HeroPager(answers: controller.heroAnswers)
                        .padding(.horizontal, 20)

                    // MARK: Send Questions to Friends
                    Text("Send Questions to Friends!")
                        .font(.title3.weight(.semibold))
                        .padding(.horizontal, 20)
                        .padding(.top, 8)

                    CategoryGrid()
                        .padding(.horizontal, 20)
                        .padding(.bottom, 100)   // space for floating tab bar
                }
            }
            .navigationTitle("Catch Up")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .topBarLeading) {
                    Button(action: { /* open side menu later */ }) {
                        Image(systemName: "line.3.horizontal")
                    }
                }
                ToolbarItemGroup(placement: .topBarTrailing) {
                    Button(action: { /* notifications */ }) {
                        Image(systemName: "bell")
                    }
                    Button(action: { /* add friend */ }) {
                        Image(systemName: "person.badge.plus")
                    }
                }
            }
            .overlay(alignment: .bottom) {
                FloatingTabBar()
                    .padding(.bottom, 16)
            }
        }
    }
}
