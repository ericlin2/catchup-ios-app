//
//  ReceivedAnswersView.swift
//  Catchup
//
//  Created by Eric Lin on 11/8/25.
//
// View/Reels/ReceivedAnswersView.swift

import SwiftUI
import UIKit

// MARK: - Simple vertical pager with page snap (TikTok/IG Reels style)
struct VerticalPager<Content: View>: View {
    @Binding var index: Int
    let count: Int
    let content: (Int) -> Content

    var body: some View {
        GeometryReader { geo in
            ScrollViewReader { proxy in
                ScrollView(.vertical, showsIndicators: false) {
                    LazyVStack(spacing: 0) {
                        ForEach(0..<count, id: \.self) { i in
                            content(i)
                                .frame(width: geo.size.width, height: geo.size.height)
                                .id(i)
                        }
                    }
                }
                .scrollDisabled(true) // <-- key: disable native scrolling
                .onChange(of: index) { _, new in
                    withAnimation(.easeInOut(duration: 0.22)) {
                        proxy.scrollTo(new, anchor: .top)
                    }
                }
                .onAppear {
                    proxy.scrollTo(index, anchor: .top)
                }
                // Snap logic based on predicted end translation (accounts for velocity)
                .gesture(
                    DragGesture(minimumDistance: 10, coordinateSpace: .local)
                        .onEnded { value in
                            let h = geo.size.height
                            let delta = value.predictedEndTranslation.height // momentum aware
                            let threshold = h * 0.15

                            var next = index
                            if delta < -threshold { next = min(index + 1, count - 1) }
                            if delta >  threshold { next = max(index - 1, 0) }

                            withAnimation(.spring(response: 0.28, dampingFraction: 0.86)) {
                                index = next
                            }
                            // ensure it lands exactly on the page
                            withAnimation(.easeInOut(duration: 0.2)) {
                                proxy.scrollTo(index, anchor: .top)
                            }
                        }
                )
            }
        }
        .ignoresSafeArea(edges: .bottom)
    }
}

// MARK: - Share helpers

/// Identifiable wrapper so `.sheet(item:)` only presents when an actual image exists.
private struct ShareItem: Identifiable {
    let id = UUID()
    let image: UIImage
}

/// UIActivityViewController wrapper with completion callback
private struct ShareSheet: UIViewControllerRepresentable {
    let activityItems: [Any]
    var onComplete: (() -> Void)? = nil

    func makeUIViewController(context: Context) -> UIActivityViewController {
        let vc = UIActivityViewController(activityItems: activityItems, applicationActivities: nil)
        vc.completionWithItemsHandler = { _, _, _, _ in
            onComplete?()
        }
        return vc
    }

    func updateUIViewController(_ uiViewController: UIActivityViewController, context: Context) {}
}

// MARK: - Snapshot helper using ImageRenderer (iOS 16+) with a fallback for earlier versions.
extension View {
    @MainActor
    func snapshotImageAsync(size: CGSize, scale: CGFloat = UIScreen.main.scale, forceDark: Bool = true) async -> UIImage? {
        // Give SwiftUI a tick to apply environment and proposed size
        await Task.yield()

        if #available(iOS 16.0, *) {
            let renderer = ImageRenderer(content: self.environment(\.colorScheme, forceDark ? .dark : .light))
            renderer.proposedSize = .init(size)
            renderer.scale = scale

            // Defer to next runloop to ensure layout at proposed size
            await Task.yield()
            return renderer.uiImage
        } else {
            let host = UIHostingController(rootView: self.environment(\.colorScheme, forceDark ? .dark : .light))
            host.view.bounds = CGRect(origin: .zero, size: size)
            host.view.backgroundColor = .clear

            // Force layout
            host.view.setNeedsLayout()
            host.view.layoutIfNeeded()

            let format = UIGraphicsImageRendererFormat()
            format.scale = scale
            let renderer = UIGraphicsImageRenderer(size: size, format: format)
            return renderer.image { _ in
                host.view.drawHierarchy(in: host.view.bounds, afterScreenUpdates: true)
            }
        }
    }
}

// MARK: - Reel Card

struct AnswerReelCard: View {
    let vm: AnswerReelVM

    // UPDATED: Drive sheet by data (Identifiable share item), not a boolean.
    @State private var shareItem: ShareItem?

    var body: some View {
        ZStack {
            // background
            LinearGradient(gradient: Gradient(colors: [
                Color.black.opacity(0.75),
                Color.black.opacity(0.95)
            ]), startPoint: .top, endPoint: .bottom)

            VStack(alignment: .leading, spacing: 16) {
                // Header (sender + category + date)
                HStack(alignment: .center, spacing: 12) {
                    // avatar (optional)
//                    ZStack {
//                        Circle().fill(.white.opacity(0.18))
//                        Image(systemName: "person.fill")
//                            .foregroundStyle(.white.opacity(0.95))
//                    }
//                    .frame(width: 36, height: 36)
                    
                    // avatar (reuses the shared AvatarView)
                    AvatarView(photoURL: vm.answer.photoURL, avatarKey: nil, size: 36)


                    VStack(alignment: .leading, spacing: 6) {
                        Text(vm.answer.name.isEmpty ? "Friend" : vm.answer.name)
                            .font(.headline.weight(.semibold))
                            .foregroundStyle(.white)

                        // category + date stacked
                        VStack(alignment: .leading, spacing: 4) {
                            if let c = vm.answer.category, !c.isEmpty {
                                Text(c)
                                    .font(.caption.weight(.semibold))
                                    .foregroundStyle(.white.opacity(0.9))
                                    .padding(.horizontal, 8)
                                    .padding(.vertical, 4)
                                    .background(Capsule().fill(.white.opacity(0.18)))
                            }

                            Text(vm.answer.createdAt.formatted(date: .abbreviated, time: .shortened))
                                .font(.caption)
                                .foregroundStyle(.white.opacity(0.75))
                        }
                    }

                    Spacer()

                    // Share button
                    Button {
                        captureAndShare()
                    } label: {
                        Image(systemName: "square.and.arrow.up")
                            .foregroundStyle(.white)
                            .padding(10)
                            .background(Circle().fill(.white.opacity(0.15)))
                    }
                    .accessibilityLabel("Share")
                }

                // Question
                VStack(alignment: .leading, spacing: 8) {
                    Text("Question")
                        .font(.subheadline.weight(.bold))
                        .foregroundStyle(.white.opacity(0.9))
                    Text(vm.answer.promptText)
                        .font(.title3.weight(.semibold))
                        .foregroundStyle(.white)
                        .padding(12)
                        .background(RoundedRectangle(cornerRadius: 14).fill(.white.opacity(0.08)))
                }

                // Answer
                VStack(alignment: .leading, spacing: 8) {
                    Text("Answer")
                        .font(.subheadline.weight(.bold))
                        .foregroundStyle(.white.opacity(0.9))
                    ScrollView { // in case of long answers
                        Text(vm.answer.text)
                            .foregroundStyle(.white)
                            .frame(maxWidth: .infinity, alignment: .leading)
                            .padding(12)
                    }
                    .frame(maxHeight: 280)
                    .background(RoundedRectangle(cornerRadius: 14).fill(.white.opacity(0.06)))
                }

                Spacer()
            }
            .padding(.horizontal, 16)
            .padding(.top, 18)
            .padding(.bottom, 26)
        }
        // UPDATED: Present when `shareItem` becomes non-nil (image is ready).
        .sheet(item: $shareItem) { item in
            ShareSheet(activityItems: [item.image]) {
                // Reset so subsequent shares present cleanly
                shareItem = nil
            }
        }
    }

    // UPDATED: Only set shareItem *after* we have a real image.
    private func captureAndShare() {
        Task { @MainActor in
            let screen = UIScreen.main.bounds.size
            let card = AnswerShareCard(vm: vm)
            if let image = await card.snapshotImageAsync(size: screen, forceDark: true) {
                shareItem = ShareItem(image: image)
            }
        }
    }
}

// A share-optimized version of the card content without buttons or animations.
private struct AnswerShareCard: View {
    let vm: AnswerReelVM

    var body: some View {
        ZStack {
            LinearGradient(gradient: Gradient(colors: [
                Color.black.opacity(0.75),
                Color.black.opacity(0.95)
            ]), startPoint: .top, endPoint: .bottom)

            VStack(alignment: .leading, spacing: 16) {
                HStack(alignment: .center, spacing: 12) {
                    ZStack {
                        Circle().fill(.white.opacity(0.18))
                        Image(systemName: "person.fill")
                            .foregroundStyle(.white.opacity(0.95))
                    }
                    .frame(width: 36, height: 36)

                    VStack(alignment: .leading, spacing: 6) {
                        Text(vm.answer.name.isEmpty ? "Friend" : vm.answer.name)
                            .font(.headline.weight(.semibold))
                            .foregroundStyle(.white)

                        VStack(alignment: .leading, spacing: 4) {
                            if let c = vm.answer.category, !c.isEmpty {
                                Text(c)
                                    .font(.caption.weight(.semibold))
                                    .foregroundStyle(.white.opacity(0.9))
                                    .padding(.horizontal, 8)
                                    .padding(.vertical, 4)
                                    .background(Capsule().fill(.white.opacity(0.18)))
                            }

                            Text(vm.answer.createdAt.formatted(date: .abbreviated, time: .shortened))
                                .font(.caption)
                                .foregroundStyle(.white.opacity(0.75))
                        }
                    }

                    Spacer()
                }

                VStack(alignment: .leading, spacing: 8) {
                    Text("Question")
                        .font(.subheadline.weight(.bold))
                        .foregroundStyle(.white.opacity(0.9))
                    Text(vm.answer.promptText)
                        .font(.title3.weight(.semibold))
                        .foregroundStyle(.white)
                        .padding(12)
                        .background(RoundedRectangle(cornerRadius: 14).fill(.white.opacity(0.08)))
                }

                VStack(alignment: .leading, spacing: 8) {
                    Text("Answer")
                        .font(.subheadline.weight(.bold))
                        .foregroundStyle(.white.opacity(0.9))
                    Text(vm.answer.text)
                        .foregroundStyle(.white)
                        .frame(maxWidth: .infinity, alignment: .leading)
                        .padding(12)
                        .background(RoundedRectangle(cornerRadius: 14).fill(.white.opacity(0.06)))
                }

                Spacer()
            }
            .padding(.horizontal, 16)
            .padding(.top, 18)
            .padding(.bottom, 26)
        }
    }
}

// MARK: - ReceivedAnswersView root

struct ReceivedAnswersView: View {
    @Environment(\.dismiss) private var dismiss
    @StateObject private var vm = ReceivedAnswersController()

    var body: some View {
        ZStack {
            if vm.items.isEmpty {
                VStack(spacing: 10) {
                    Image(systemName: "text.bubble.fill").font(.largeTitle).foregroundStyle(.secondary)
                    Text("No shared answers yet").foregroundStyle(.secondary)
                }
                .frame(maxWidth: .infinity, maxHeight: .infinity) // fill viewport
                .background(Color.white)
            } else {
                VerticalPager(index: $vm.currentIndex, count: vm.items.count) { i in
                    AnswerReelCard(vm: vm.items[i])
                }
            }
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity) // ensure full-screen height
        .background(Color.black.ignoresSafeArea())
        .onAppear { vm.start() }
        .onDisappear { vm.stop() }
        .navigationBarTitleDisplayMode(.inline)
    }
}
