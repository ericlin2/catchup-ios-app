//
//  FloatingTabBar.swift
//  Catchup
//
//  Created by Nick Jitjang on 10/29/25.
//

import SwiftUI

struct FloatingTabBar: View {
    @State private var selected: Int = 0
    var body: some View {
        HStack(spacing: 28) {
            TabIcon("greetingcard", idx: 0, selected: $selected)
            TabIcon("star", idx: 1, selected: $selected)
            TabIcon("text.bubble.fill", idx: 2, selected: $selected)
            TabIcon("person.fill", idx: 3, selected: $selected)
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
    let systemName: String
    let idx: Int
    @Binding var selected: Int
    init(_ name: String, idx: Int, selected: Binding<Int>) {
        self.systemName = name; self.idx = idx; self._selected = selected
    }
    var body: some View {
        Button {
            withAnimation(.spring(response: 0.25, dampingFraction: 0.9)) { selected = idx }
        } label: {
            Image(systemName: systemName)
                .imageScale(.large)
                .font(selected == idx ? .system(size: 20, weight: .semibold) : .system(size: 20, weight: .regular))
                .foregroundStyle(selected == idx ? Color.accentColor : Color.primary)
                .padding(10)
                .background(
                    Circle().fill(selected == idx ? Color.accentColor.opacity(0.12) : .clear)
                )
        }
        .buttonStyle(.plain)
    }
}
