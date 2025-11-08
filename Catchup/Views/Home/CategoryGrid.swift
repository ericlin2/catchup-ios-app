// View/Home/CategoryGrid.swift
import SwiftUI

struct CategoryGrid: View {
    var onSelect: (QuestionCategory) -> Void

    private let items: [CategoryItem] = [
        .init(category: .selfReflection,
              title: "Self Reflection",
              subtitle: "Think about how you’ve grown!",
              color: Color("CU.Orange"),
              icon: "figure.mind.and.body"),
        .init(category: .memories,
              title: "Memories",
              subtitle: "Talk about your favorite times!",
              color: Color("CU.Indigo"),
              icon: "sparkles")
    ]

    var body: some View {
        LazyVGrid(columns: [GridItem(.flexible(), spacing: 16),
                            GridItem(.flexible(), spacing: 16)],
                  spacing: 16) {
            ForEach(items) { it in
                CategoryCard(item: it) {
                    onSelect(it.category)
                }
            }
            // placeholders to complete the grid look
            RoundedRectangle(cornerRadius: 22).fill(Color("CU.Yellow")).frame(height: 130)
            RoundedRectangle(cornerRadius: 22).fill(Color("CU.Pink")).frame(height: 130)
        }
    }
}

struct CategoryItem: Identifiable {
    let id = UUID()
    let category: QuestionCategory
    let title: String
    let subtitle: String
    let color: Color
    let icon: String
}

struct CategoryCard: View {
    let item: CategoryItem
    var onTap: () -> Void

    var body: some View {
        Button(action: onTap) {
            ZStack(alignment: .bottomLeading) {
                RoundedRectangle(cornerRadius: 22, style: .continuous)
                    .fill(item.color)
                VStack(alignment: .leading, spacing: 6) {
                    HStack {
                        Spacer()
                        Image(systemName: item.icon)
                            .font(.title3)
                            .foregroundStyle(.white.opacity(0.9))
                    }
                    Spacer()
                    Text(item.title).font(.headline).foregroundStyle(.white)
                    Text(item.subtitle).font(.caption).foregroundStyle(.white.opacity(0.8))
                }
                .padding(16)
                .background(
                    VStack { Spacer()
                        RoundedRectangle(cornerRadius: 18)
                            .fill(.black.opacity(0.15))
                            .frame(height: 40)
                    }
                )
            }
            .frame(height: 130)
            .shadow(color: .black.opacity(0.08), radius: 8, y: 6)
        }
        .buttonStyle(.plain)
    }
}
