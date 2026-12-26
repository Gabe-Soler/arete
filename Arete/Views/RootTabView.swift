import SwiftUI

struct RootTabView: View {
    @Environment(AreteStore.self) private var store
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    @State private var showSplash = true
    @State private var splashOpacity: Double = 1
    @State private var splashScale: CGFloat = 1
    @State private var contentRevealed = false

    var body: some View {
        @Bindable var store = store

        ZStack {
            TabView(selection: $store.selectedTab) {
                Tab(AreteTab.today.title, systemImage: AreteTab.today.systemImage, value: .today) {
                    TodayView(contentRevealed: contentRevealed)
                }

                Tab(AreteTab.train.title, systemImage: AreteTab.train.systemImage, value: .train) {
                    TrainView()
                }

                Tab(AreteTab.meals.title, systemImage: AreteTab.meals.systemImage, value: .meals) {
                    MealsView()
                }

                Tab(AreteTab.shop.title, systemImage: AreteTab.shop.systemImage, value: .shop) {
                    ShopView()
                }
            }
            .sheet(isPresented: $store.showingSettings) {
                SettingsSheet()
            }
            .fullScreenCover(item: $store.activeWorkout) { draft in
                ActiveWorkoutSheet(draft: draft)
            }

            if showSplash {
                AreteLaunchSplash()
                    .opacity(splashOpacity)
                    .scaleEffect(splashScale)
                    .ignoresSafeArea()
                    .zIndex(10)
                    .allowsHitTesting(splashOpacity > 0.2)
            }
        }
        .task {
            await runLaunchTransition()
        }
    }

    @MainActor
    private func runLaunchTransition() async {
        guard showSplash else { return }

        try? await Task.sleep(for: .milliseconds(750))

        if reduceMotion {
            contentRevealed = true
            withAnimation(.easeOut(duration: 0.25)) {
                splashOpacity = 0
            }
            try? await Task.sleep(for: .milliseconds(260))
            showSplash = false
            return
        }

        withAnimation(.easeInOut(duration: 0.42)) {
            splashOpacity = 0
            splashScale = 1.03
        }

        try? await Task.sleep(for: .milliseconds(140))
        contentRevealed = true

        try? await Task.sleep(for: .milliseconds(320))
        showSplash = false
    }
}

private struct AreteLaunchSplash: View {
    var body: some View {
        ZStack {
            Color(uiColor: .systemBackground)

            VStack(spacing: 16) {
                Image("AreteMark")
                    .resizable()
                    .scaledToFit()
                    .frame(width: 112, height: 112)
                    .foregroundStyle(AreteColor.ink)

                Text("Arete")
                    .font(.title.weight(.bold))
                    .tracking(-0.4)
                    .foregroundStyle(AreteColor.ink)
            }
        }
        .accessibilityElement(children: .ignore)
        .accessibilityLabel("Arete")
    }
}
