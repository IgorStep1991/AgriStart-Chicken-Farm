import SwiftUI
import SwiftData

enum AppTab: Hashable {
    case dashboard
    case finance
    case documents
    case school
    case profile
}

struct RootView: View {
    @AppStorage("hasCompletedOnboarding") private var hasCompletedOnboarding = false
    @State private var selectedTab: AppTab = .dashboard

    var body: some View {
        Group {
            if hasCompletedOnboarding {
                MainTabView(selectedTab: $selectedTab)
            } else {
                OnboardingView {
                    hasCompletedOnboarding = true
                }
            }
        }
        .tint(AppTheme.gold)
    }
}

struct MainTabView: View {
    @Binding var selectedTab: AppTab

    var body: some View {
        TabView(selection: $selectedTab) {
            NavigationStack {
                DashboardView(selectedTab: $selectedTab)
            }
            .tabItem { Label("Dashboard", systemImage: "house") }
            .tag(AppTab.dashboard)

            NavigationStack {
                FinanceView()
            }
            .tabItem { Label("Finance", systemImage: "chart.line.uptrend.xyaxis") }
            .tag(AppTab.finance)

            NavigationStack {
                DocumentsView()
            }
            .tabItem { Label("Farmer Safe", systemImage: "folder.badge.gearshape") }
            .tag(AppTab.documents)

            NavigationStack {
                SchoolView()
            }
            .tabItem { Label("School", systemImage: "graduationcap") }
            .tag(AppTab.school)

            NavigationStack {
                ProfileView()
            }
            .tabItem { Label("Profile", systemImage: "person") }
            .tag(AppTab.profile)
        }
        .toolbarBackground(AppTheme.background, for: .tabBar)
        .toolbarBackground(.visible, for: .tabBar)
    }
}

struct OnboardingView: View {
    let completion: () -> Void
    @State private var page = 0

    private let pages = [
        ("onboarding_expense_illustration", "Track Every Farm Expense", "Log daily costs for feed, equipment, logistics, and more so you always know where your money is going."),
        ("onboarding_documents_illustration", "Keep Your Documents Safe", "Store contracts, licenses, certificates, and tax records in one local place with expiration alerts."),
        ("onboarding_growth_illustration", "Grow Your Farm Business", "Monitor income, build a tax reserve, and use practical guidance to scale your operation.")
    ]

    var body: some View {
        VStack(spacing: 0) {
            HStack {
                Spacer()
                Button("Skip", action: completion)
                    .foregroundStyle(AppTheme.muted)
                    .padding(16)
            }

            TabView(selection: $page) {
                ForEach(pages.indices, id: \.self) { index in
                    VStack(spacing: 24) {
                        ResilientAssetImage(name: pages[index].0, mode: .contain)
                            .frame(height: 330)
                            .padding(.horizontal, 42)

                        VStack(spacing: 18) {
                            HStack(spacing: 7) {
                                ForEach(pages.indices, id: \.self) { dot in
                                    Capsule()
                                        .fill(dot == page ? AppTheme.gold : Color.white.opacity(0.3))
                                        .frame(width: dot == page ? 24 : 8, height: 8)
                                }
                            }
                            Text(pages[index].1)
                                .font(.title.bold())
                                .multilineTextAlignment(.center)
                            Text(pages[index].2)
                                .foregroundStyle(AppTheme.muted)
                                .multilineTextAlignment(.center)
                                .lineSpacing(4)
                            Button(index == pages.count - 1 ? "Get Started" : "Continue") {
                                if index == pages.count - 1 {
                                    completion()
                                } else {
                                    withAnimation { page += 1 }
                                }
                            }
                            .buttonStyle(PrimaryButtonStyle())
                        }
                        .padding(24)
                        .background(AppTheme.surface)
                        .clipShape(UnevenRoundedRectangle(topLeadingRadius: 30, topTrailingRadius: 30))
                    }
                    .tag(index)
                }
            }
            .tabViewStyle(.page(indexDisplayMode: .never))
        }
        .appScreen()
    }
}
