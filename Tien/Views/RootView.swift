import SwiftUI
import Combine

struct RootView: View {
    @EnvironmentObject private var store: EntryStore
    @EnvironmentObject private var settings: AppSettings
    @Environment(\.scenePhase) private var scenePhase
    @AppStorage("hasOnboarded") private var hasOnboarded = false

    @State private var gateEntry: DayEntry?
    @State private var showWelcome = false
    @State private var celebration: Celebration?

    var body: some View {
        TabView {
            TodayView()
                .tabItem { Label("Vandaag", systemImage: "square.and.pencil") }

            CoachView()
                .tabItem { Label("Coach", systemImage: "sparkles") }

            InsightsView()
                .tabItem { Label("Inzicht", systemImage: "chart.line.uptrend.xyaxis") }

            ArchiveView()
                .tabItem { Label("Teruglezen", systemImage: "book.closed") }

            SettingsView()
                .tabItem { Label("Instellingen", systemImage: "gearshape") }
        }
        .fullScreenCover(item: $gateEntry) { entry in
            ReadFlowView(entry: entry, mode: .gate) {
                store.completeGate(for: entry)
                gateEntry = nil
            }
        }
        .fullScreenCover(item: $celebration) { celebration in
            CelebrationView(celebration: celebration) {
                self.celebration = nil
            }
        }
        .fullScreenCover(isPresented: $showWelcome) {
            WelcomeView {
                hasOnboarded = true
                showWelcome = false
            }
            .interactiveDismissDisabled()
        }
        .onAppear {
            if hasOnboarded {
                if store.gateEntry(settings: settings) != nil {
                    evaluateGate()
                } else {
                    maybeCelebrate()
                }
            } else {
                showWelcome = true
            }
            Task {
                await NotificationManager.shared.refresh(settings: settings)
            }
        }
        .onChange(of: scenePhase) { phase in
            if phase == .active {
                evaluateGate()
            }
        }
        .onChange(of: showWelcome) { isShowing in
            if !isShowing {
                evaluateGate()
                maybeCelebrate()
            }
        }
        .onChange(of: gateEntry) { entry in
            if entry == nil {
                maybeCelebrate()
            }
        }
        .onChange(of: store.todayIsComplete) { isComplete in
            if isComplete {
                maybeCelebrate()
            }
        }
        .onReceive(NotificationCenter.default.publisher(for: .NSCalendarDayChanged)) { _ in
            evaluateGate()
        }
    }

    private func evaluateGate() {
        guard gateEntry == nil, !showWelcome, celebration == nil else { return }
        if let entry = store.gateEntry(settings: settings) {
            gateEntry = entry
        }
    }

    private func maybeCelebrate() {
        guard celebration == nil, gateEntry == nil, !showWelcome else { return }

        let stats = store.stats()

        if let milestone = store.uncelebratedMilestone(streak: stats.currentStreak) {
            celebration = Celebration(streak: stats.currentStreak, milestone: milestone)
            store.markMilestoneCelebrated(milestone)
            store.markTodayCelebrated()
            return
        }

        if store.shouldCelebrateToday() {
            celebration = Celebration(streak: stats.currentStreak, milestone: nil)
            store.markTodayCelebrated()
        }
    }
}
