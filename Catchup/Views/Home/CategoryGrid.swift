//
//  CategoryGrid.swift
//  Catchup
//
//  Created by Nick Jitjang on 10/29/25.
//

import SwiftUI

struct CategoryGrid: View {
    let items: [CategoryItem] = [
        .init(title: "Self Reflection",
              subtitle: "Think about how you’ve grown!",
              color: Color("CU.Orange"),
              icon: "figure.mind.and.body"),
        .init(title: "Memories",
              subtitle: "Talk about your favorite times!",
              color: Color("CU.Indigo"),
              icon: "sparkles")
    ]

    var body: some View {
        LazyVGrid(columns: [GridItem(.flexible(), spacing: 16),
                            GridItem(.flexible(), spacing: 16)],
                  spacing: 16) {
            ForEach(items) { it in
                CategoryCard(item: it)
            }
            // add placeholders to fill the row look
            RoundedRectangle(cornerRadius: 22).fill(Color("CU.Yellow")).frame(height: 130)
            RoundedRectangle(cornerRadius: 22).fill(Color("CU.Pink")).frame(height: 130)
        }
    }
}

struct CategoryItem: Identifiable {
    let id = UUID()
    let title: String
    let subtitle: String
    let color: Color
    let icon: String
}

struct CategoryCard: View {
    let item: CategoryItem
    var body: some View {
        ZStack(alignment: .bottomLeading) {
            RoundedRectangle(cornerRadius: 22, style: .continuous)
                .fill(item.color)
            VStack(alignment: .leading, spacing: 6) {
                HStack {
                    Spacer()
                    Image(systemName: item.icon).font(.title3).foregroundStyle(.white.opacity(0.9))
                }
                Spacer()
                Text(item.title).font(.headline).foregroundStyle(.white)
                Text(item.subtitle).font(.caption).foregroundStyle(.white.opacity(0.8))
            }
            .padding(16)
            .background(
                // subtle bottom pill
                VStack { Spacer()
                    RoundedRectangle(cornerRadius: 18).fill(.black.opacity(0.15)).frame(height: 40)
                }
            )
        }
        .frame(height: 130)
        .shadow(color: .black.opacity(0.08), radius: 8, y: 6)
        .onTapGesture { /* navigate to category flow later */ }
    }
}
