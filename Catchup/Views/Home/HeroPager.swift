//
//  HeroPager.swift
//  Catchup
//
//  Created by Nick Jitjang on 10/29/25.
//
import SwiftUI

struct HeroPager: View {
    let answers: [AnswerCardVM]
    @State private var index: Int = 0
    
    var onOpenInbox: (() -> Void)? = nil

    var body: some View {
        ZStack {
            VStack(spacing: 12) {
                TabView(selection: $index) {
                    ForEach(Array(answers.enumerated()), id: \.offset) { i, vm in
                        HeroAnswerCard(vm: vm).tag(i)
                    }
                }
                .frame(height: 220)
                .tabViewStyle(.page(indexDisplayMode: .never))

                // dots
                HStack(spacing: 8) {
                    ForEach(answers.indices, id: \.self) { i in
                        Circle()
                            .fill(i == index ? Color.accentColor : Color.accentColor.opacity(0.25))
                            .frame(width: i == index ? 10 : 7, height: i == index ? 10 : 7)
                            .animation(.easeInOut(duration: 0.2), value: index)
                    }
                }
            }
        }
        // Make the whole hero area tappable to open the reels inbox
        .contentShape(Rectangle())
        .onTapGesture { onOpenInbox?() }

    }
}

struct HeroAnswerCard: View {
    let vm: AnswerCardVM

    var body: some View {
        ZStack(alignment: .bottomLeading) {
            // background
            RoundedRectangle(cornerRadius: 22, style: .continuous)
                .fill(Color("CU.Orange"))
            // prompt text
            VStack(alignment: .leading, spacing: 0) {
                Text(vm.promptText)
                    .font(.title3.weight(.semibold))
                    .foregroundStyle(.black.opacity(0.9))
                    .padding(20)
                Spacer()
            }

            // bottom band with avatar + author + heart
            HStack(spacing: 12) {
                Image(systemName: vm.avatarSystemImage)
                    .resizable()
                    .scaledToFit()
                    .frame(width: 38, height: 38)
                    .foregroundStyle(.white)
                    .padding(6)
                    .background(Circle().fill(.white.opacity(0.25)))

                Text("\(vm.authorName) answered!")
                    .font(.headline.weight(.semibold))
                    .foregroundStyle(.white)

                Spacer()

                Button(action: { /* like */ }) {
                    Image(systemName: "heart.fill")
                        .foregroundStyle(.white)
                        .padding(8)
                        .background(Circle().fill(.white.opacity(0.25)))
                }
                .buttonStyle(.plain)
            }
            .padding(.horizontal, 16)
            .padding(.vertical, 10)
            .background(
                RoundedRectangle(cornerRadius: 22, style: .continuous)
                    .fill(Color("CU.Brown"))
                    .frame(height: 64)
                    .offset(y: 0),
                alignment: .bottom
            )
        }
        .frame(maxWidth: .infinity, minHeight: 220, maxHeight: 220)
        .shadow(color: .black.opacity(0.08), radius: 10, y: 6)
    }
}

