import SwiftUI
import SwiftData

// MARK: - ContentView (Custom Tab Bar Navigation)

struct ContentView: View {
    @State private var selectedTab: Tab = .home
    @State private var showNewCase = false
    @Namespace private var tabAnimation

    enum Tab: String, CaseIterable {
        case home, newCase, history, settings

        var title: String {
            switch self {
            case .home: return "Home"
            case .newCase: return "New"
            case .history: return "History"
            case .settings: return "Settings"
            }
        }

        var icon: String {
            switch self {
            case .home: return "house.fill"
            case .newCase: return "plus.circle.fill"
            case .history: return "clock.fill"
            case .settings: return "gearshape.fill"
            }
        }
    }

    var body: some View {
        ZStack(alignment: .bottom) {
            // Tab content
            Group {
                switch selectedTab {
                case .home:
                    HomeView(showNewCase: $showNewCase)
                case .newCase:
                    NewCaseView {
                        withAnimation(.spring(response: 0.35, dampingFraction: 0.8)) {
                            selectedTab = .home
                        }
                    }
                case .history:
                    HistoryView()
                case .settings:
                    SettingsView()
                }
            }
            .frame(maxWidth: .infinity, maxHeight: .infinity)

            // Custom floating tab bar (hidden during New Case flow)
            if selectedTab != .newCase {
                customTabBar
                    .transition(.move(edge: .bottom).combined(with: .opacity))
            }
        }
        .background(Color.mlcBackground)
        .preferredColorScheme(.light)
        .onChange(of: showNewCase) { _, newValue in
            if newValue {
                withAnimation(.spring(response: 0.35, dampingFraction: 0.8)) {
                    selectedTab = .newCase
                }
                showNewCase = false
            }
        }
    }

    // MARK: - Custom Tab Bar

    private var customTabBar: some View {
        HStack(spacing: 0) {
            ForEach(Tab.allCases, id: \.self) { tab in
                tabButton(for: tab)
            }
        }
        .padding(.horizontal, 8)
        .padding(.vertical, 10)
        .background(
            RoundedRectangle(cornerRadius: 24)
                .fill(.ultraThinMaterial)
                .shadow(color: Color.black.opacity(0.12), radius: 20, x: 0, y: -4)
        )
        .overlay(
            RoundedRectangle(cornerRadius: 24)
                .stroke(Color.white.opacity(0.3), lineWidth: 0.5)
        )
        .padding(.horizontal, 24)
        .padding(.bottom, 8)
    }

    private func tabButton(for tab: Tab) -> some View {
        Button {
            let impactFeedback = UIImpactFeedbackGenerator(style: .light)
            impactFeedback.impactOccurred()
            withAnimation(.spring(response: 0.35, dampingFraction: 0.8)) {
                selectedTab = tab
            }
        } label: {
            HStack(spacing: 6) {
                Image(systemName: tab.icon)
                    .font(.system(size: selectedTab == tab ? 16 : 18, weight: .semibold))
                    .symbolEffect(.bounce, value: selectedTab == tab)

                if selectedTab == tab {
                    Text(tab.title)
                        .font(.system(size: 13, weight: .semibold))
                        .lineLimit(1)
                        .transition(.asymmetric(
                            insertion: .scale(scale: 0.5).combined(with: .opacity),
                            removal: .scale(scale: 0.5).combined(with: .opacity)
                        ))
                }
            }
            .foregroundColor(selectedTab == tab ? .white : .mlcTextSecondary)
            .padding(.horizontal, selectedTab == tab ? 14 : 10)
            .padding(.vertical, 10)
            .background {
                if selectedTab == tab {
                    Capsule()
                        .fill(LinearGradient.mlcPrimary)
                        .matchedGeometryEffect(id: "tabPill", in: tabAnimation)
                        .shadow(color: Color.mlcBlue.opacity(0.3), radius: 8, x: 0, y: 2)
                }
            }
            .contentShape(Capsule())
        }
        .buttonStyle(.plain)
        .frame(maxWidth: .infinity)
    }
}

// MARK: - Preview

#Preview {
    ContentView()
        .modelContainer(for: [MLCCase.self, WoundEntry.self], inMemory: true)
}
