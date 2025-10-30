//
//  Homeview.swift
//  Catchup
//
//  Created by Nick Jitjang on 10/29/25.
//

import SwiftUI

struct HomeView: View {
    @StateObject private var controller = HomeController()
    @State private var showNotifications = false
    @State private var showAddFriend = false
    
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
                }
            }
            .navigationTitle("Catch Up")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                // remove leading hamburger
                ToolbarItemGroup(placement: .topBarTrailing) {
                    Button { showNotifications = true } label: { Image(systemName: "bell") }
                    Button { showAddFriend = true } label: { Image(systemName: "person.badge.plus") }
                }
            }
            .sheet(isPresented: $showNotifications) {
                NotificationsView()
                    .presentationDetents([.medium, .large])
            }
            .sheet(isPresented: $showAddFriend) {
                AddFriendView()
                    .presentationDetents([.large])
            }
            .overlay(alignment: .bottom) {
                FloatingTabBar().padding(.bottom, 16)
            }
        }
    }
}

