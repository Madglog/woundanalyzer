import SwiftUI
import SwiftData

struct HomeView: View {
    @Environment(\.modelContext) private var modelContext
    @Query(sort: \MLCCase.createdAt, order: .reverse) private var allCases: [MLCCase]
    @Binding var showNewCase: Bool
    @State private var animateHeader = false

    // MARK: - Computed Stats

    private var totalCases: Int { allCases.count }

    private var thisMonthCases: Int {
        let calendar = Calendar.current
        let now = Date()
        return allCases.filter { calendar.isDate($0.createdAt, equalTo: now, toGranularity: .month) }.count
    }

    private var pendingCases: Int {
        allCases.filter { $0.status == .draft }.count
    }

    private var recentCases: [MLCCase] {
        Array(allCases.prefix(5))
    }

    // MARK: - Body

    var body: some View {
        NavigationStack {
            ScrollView(showsIndicators: false) {
                VStack(spacing: 0) {
                    headerGradient
                    mainContent
                }
            }
            .background(Color.mlcBackground)
            .ignoresSafeArea(edges: .top)
        }
        .onAppear {
            withAnimation(.easeOut(duration: 0.8)) {
                animateHeader = true
            }
        }
    }

    // MARK: - Header

    private var headerGradient: some View {
        ZStack {
            LinearGradient.mlcHeader

            // Decorative circles
            Circle()
                .fill(Color.white.opacity(0.06))
                .frame(width: 220, height: 220)
                .offset(x: 130, y: -50)
                .blur(radius: 2)

            Circle()
                .fill(Color.white.opacity(0.04))
                .frame(width: 160, height: 160)
                .offset(x: -110, y: 40)
                .blur(radius: 1)

            Circle()
                .fill(Color.white.opacity(0.03))
                .frame(width: 100, height: 100)
                .offset(x: 60, y: 60)

            VStack(spacing: 14) {
                Spacer()
                    .frame(height: 52)

                Image(systemName: "cross.case.fill")
                    .font(.system(size: 40, weight: .light))
                    .foregroundColor(.white.opacity(0.2))
                    .scaleEffect(animateHeader ? 1.0 : 0.6)
                    .opacity(animateHeader ? 1.0 : 0.0)

                Text("MLC Wound Analyzer")
                    .font(.system(size: 28, weight: .bold, design: .rounded))
                    .foregroundColor(.white)
                    .opacity(animateHeader ? 1.0 : 0.0)
                    .offset(y: animateHeader ? 0 : 10)

                Text("AI-Assisted Medico-Legal Certificates")
                    .font(.system(size: 15, weight: .medium))
                    .foregroundColor(.white.opacity(0.8))
                    .opacity(animateHeader ? 1.0 : 0.0)
                    .offset(y: animateHeader ? 0 : 8)

                Spacer()
                    .frame(height: 24)
            }
            .padding(.horizontal, 24)
        }
        .frame(height: 250)
        .clipShape(RoundedCornerShape(corners: [.bottomLeft, .bottomRight], radius: 32))
    }

    // MARK: - Main Content

    private var mainContent: some View {
        VStack(spacing: 22) {
            // Stats row (overlapping header)
            statsRow
                .padding(.top, -26)

            // Quick Actions
            quickActionsSection
                .padding(.horizontal, 20)

            // Recent Cases
            recentCasesSection
                .padding(.horizontal, 20)

            Spacer(minLength: 100)
        }
    }

    // MARK: - Stats Row

    private var statsRow: some View {
        HStack(spacing: 12) {
            StatCard(icon: "folder.fill", value: "\(totalCases)", label: "Total Cases", color: .mlcBlue)
            StatCard(icon: "calendar", value: "\(thisMonthCases)", label: "This Month", color: .mlcGreen)
            StatCard(icon: "clock.badge.exclamationmark", value: "\(pendingCases)", label: "Pending", color: .mlcAmber)
        }
        .padding(.horizontal, 20)
    }

    // MARK: - Quick Actions

    private var quickActionsSection: some View {
        VStack(alignment: .leading, spacing: 12) {
            SectionHeader(title: "Quick Actions", icon: "bolt.fill")

            HStack(spacing: 14) {
                // New MLC Case
                Button {
                    let impact = UIImpactFeedbackGenerator(style: .medium)
                    impact.impactOccurred()
                    showNewCase = true
                } label: {
                    quickActionCard(
                        icon: "stethoscope",
                        title: "New MLC Case",
                        subtitle: "Start documentation",
                        gradient: LinearGradient.mlcPrimary
                    )
                }
                .buttonStyle(ScaleButtonStyle())

                // Scan Wound
                Button {
                    let impact = UIImpactFeedbackGenerator(style: .medium)
                    impact.impactOccurred()
                    showNewCase = true
                } label: {
                    quickActionCard(
                        icon: "camera.fill",
                        title: "Scan Wound",
                        subtitle: "Capture & analyze",
                        gradient: LinearGradient(
                            colors: [Color.mlcGreen, Color.mlcGreen.opacity(0.7)],
                            startPoint: .topLeading,
                            endPoint: .bottomTrailing
                        )
                    )
                }
                .buttonStyle(ScaleButtonStyle())
            }
        }
    }

    private func quickActionCard(icon: String, title: String, subtitle: String, gradient: LinearGradient) -> some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack {
                Image(systemName: icon)
                    .font(.system(size: 22, weight: .semibold))
                    .foregroundColor(.white)
                Spacer()
                Image(systemName: "arrow.right.circle.fill")
                    .font(.system(size: 18))
                    .foregroundColor(.white.opacity(0.6))
            }

            Spacer()

            VStack(alignment: .leading, spacing: 3) {
                Text(title)
                    .font(.system(size: 16, weight: .bold))
                    .foregroundColor(.white)

                Text(subtitle)
                    .font(.system(size: 12, weight: .medium))
                    .foregroundColor(.white.opacity(0.75))
            }
        }
        .padding(16)
        .frame(maxWidth: .infinity, minHeight: 120, alignment: .topLeading)
        .background(gradient)
        .cornerRadius(16)
        .shadow(color: Color.mlcNavy.opacity(0.2), radius: 10, x: 0, y: 4)
    }

    // MARK: - Recent Cases

    private var recentCasesSection: some View {
        VStack(alignment: .leading, spacing: 12) {
            SectionHeader(title: "Recent Cases", icon: "clock.arrow.circlepath")

            if recentCases.isEmpty {
                emptyState
            } else {
                VStack(spacing: 10) {
                    ForEach(recentCases) { mlcCase in
                        NavigationLink(destination: CaseDetailView(mlcCase: mlcCase)) {
                            CaseRow(mlcCase: mlcCase)
                        }
                        .buttonStyle(.plain)
                    }
                }
            }
        }
    }

    // MARK: - Empty State

    private var emptyState: some View {
        VStack(spacing: 18) {
            ZStack {
                Circle()
                    .fill(Color.mlcSky.opacity(0.5))
                    .frame(width: 90, height: 90)

                Image(systemName: "tray")
                    .font(.system(size: 36, weight: .light))
                    .foregroundStyle(LinearGradient.mlcPrimary)
            }

            Text("No cases yet")
                .font(.system(size: 18, weight: .semibold))
                .foregroundColor(.mlcNavy)

            Text("Tap \"New MLC Case\" above to begin\ndocumenting your first case")
                .font(.system(size: 14))
                .foregroundColor(.mlcTextSecondary)
                .multilineTextAlignment(.center)
                .lineSpacing(2)
        }
        .frame(maxWidth: .infinity)
        .padding(.vertical, 40)
        .cardStyle()
    }

}

// MARK: - Stat Card

struct StatCard: View {
    let icon: String
    let value: String
    let label: String
    let color: Color

    @State private var appeared = false

    var body: some View {
        VStack(spacing: 8) {
            Image(systemName: icon)
                .font(.system(size: 18, weight: .semibold))
                .foregroundColor(color)

            Text(value)
                .font(.system(size: 26, weight: .bold, design: .rounded))
                .foregroundColor(.mlcNavy)
                .contentTransition(.numericText())

            Text(label)
                .font(.system(size: 11, weight: .medium))
                .foregroundColor(.mlcTextSecondary)
                .lineLimit(1)
        }
        .frame(maxWidth: .infinity)
        .padding(.vertical, 18)
        .background(Color.white)
        .cornerRadius(14)
        .shadow(color: Color.black.opacity(0.06), radius: 8, x: 0, y: 2)
        .scaleEffect(appeared ? 1.0 : 0.85)
        .opacity(appeared ? 1.0 : 0.0)
        .onAppear {
            withAnimation(.spring(response: 0.5, dampingFraction: 0.7).delay(0.1)) {
                appeared = true
            }
        }
    }
}

// MARK: - Case Row

struct CaseRow: View {
    let mlcCase: MLCCase

    private var statusColor: Color {
        switch mlcCase.status {
        case .completed: return .mlcGreen
        case .analyzed: return .mlcBlue
        case .draft: return .mlcAmber
        }
    }

    private var statusLabel: String {
        mlcCase.status.displayName
    }

    private var displayName: String {
        mlcCase.patientName.isEmpty ? "Unnamed Patient" : mlcCase.patientName
    }

    var body: some View {
        HStack(spacing: 14) {
            ZStack {
                Circle()
                    .fill(statusColor.opacity(0.12))
                    .frame(width: 44, height: 44)
                Image(systemName: mlcCase.status == .completed ? "checkmark.circle.fill" : "doc.text.fill")
                    .font(.system(size: 18, weight: .medium))
                    .foregroundColor(statusColor)
            }

            VStack(alignment: .leading, spacing: 4) {
                Text(displayName)
                    .font(.system(size: 16, weight: .semibold))
                    .foregroundColor(.mlcNavy)
                    .lineLimit(1)

                HStack(spacing: 6) {
                    Text(mlcCase.serialNumber)
                        .font(.system(size: 12, weight: .medium, design: .monospaced))
                        .foregroundColor(.mlcBlue)
                        .padding(.horizontal, 8)
                        .padding(.vertical, 2)
                        .background(Color.mlcLightBlue)
                        .cornerRadius(6)

                    Text(mlcCase.createdAt, format: .dateTime.month(.abbreviated).day().year())
                        .font(.system(size: 12))
                        .foregroundColor(.mlcTextSecondary)
                }
            }

            Spacer()

            // Status badge
            HStack(spacing: 5) {
                Circle()
                    .fill(statusColor)
                    .frame(width: 7, height: 7)
                Text(statusLabel)
                    .font(.system(size: 12, weight: .medium))
                    .foregroundColor(statusColor)
            }

            Image(systemName: "chevron.right")
                .font(.system(size: 12, weight: .semibold))
                .foregroundColor(.mlcTextSecondary.opacity(0.5))
        }
        .padding(14)
        .background(Color.white)
        .cornerRadius(14)
        .shadow(color: Color.black.opacity(0.04), radius: 6, x: 0, y: 2)
    }
}

// MARK: - Scale Button Style

struct ScaleButtonStyle: ButtonStyle {
    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .scaleEffect(configuration.isPressed ? 0.96 : 1.0)
            .animation(.spring(response: 0.25, dampingFraction: 0.7), value: configuration.isPressed)
    }
}

// MARK: - Preview

#Preview {
    HomeView(showNewCase: .constant(false))
        .modelContainer(for: MLCCase.self, inMemory: true)
}
