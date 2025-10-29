//
//  FloatingTabBar.swift
//  Catchup
//
//  Created by Nick Jitjang on 10/29/25.
//

import SwiftUI

struct FloatingTabBar: View {
    @EnvironmentObject var router: TabRouter
    var body: some View {
        HStack(spacing: 28) {
            TabIcon(systemName: "greetingcard", tab: .home)
            TabIcon(systemName: "star", tab: .prompt)
            TabIcon(systemName: "text.bubble.fill", tab: .inbox)
            TabIcon(systemName: "person.fill", tab: .profile)
        }
        .padding(.horizontal, 24)
        .padding(.vertical, 14)
        .background(
            Capsule().fill(.ultraThickMaterial)
                .shadow(color: .black.opacity(0.08), radius: 10, y: 6)
        )
        .padding(.horizontal, 24)
    }
}

private struct TabIcon: View {
    @EnvironmentObject var router: TabRouter
    let systemName: String
    let tab: AppTab

    var body: some View {
        Button {
            withAnimation(.spring(response: 0.25, dampingFraction: 0.9)) {
                router.selected = tab
            }
        } label: {
            Image(systemName: systemName)
                .imageScale(.large)
                .foregroundStyle(router.selected == tab ? Color.accentColor : Color.secondary)
                .padding(10)
                .background(
                    Circle().fill(router.selected == tab ? Color.accentColor.opacity(0.12) : .clear)
                )
        }
        .buttonStyle(.plain)
    }
}
