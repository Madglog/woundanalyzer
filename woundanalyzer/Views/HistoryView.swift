import SwiftUI
import SwiftData

struct HistoryView: View {
    @Environment(\.modelContext) private var modelContext
    @Query(sort: \MLCCase.createdAt, order: .reverse) private var allCases: [MLCCase]

    @State private var searchText = ""
    @State private var selectedFilter: CaseFilter = .all

    enum CaseFilter: String, CaseIterable {
        case all = "All"
        case draft = "Draft"
        case completed = "Completed"
    }

    // MARK: - Filtered Cases

    private var filteredCases: [MLCCase] {
        var cases = allCases

        // Apply status filter
        switch selectedFilter {
        case .all:
            break
        case .draft:
            cases = cases.filter { $0.status == .draft }
        case .completed:
            cases = cases.filter { $0.status == .analyzed || $0.status == .completed }
        }

        // Apply search filter
        if !searchText.isEmpty {
            cases = cases.filter {
                $0.patientName.localizedCaseInsensitiveContains(searchText) ||
                $0.serialNumber.localizedCaseInsensitiveContains(searchText)
            }
        }

        return cases
    }

    // MARK: - Body

    var body: some View {
        NavigationStack {
            VStack(spacing: 0) {
                // Filter bar
                filterBar
                    .padding(.horizontal, 20)
                    .padding(.top, 8)
                    .padding(.bottom, 12)

                if filteredCases.isEmpty {
                    emptyState
                } else {
                    caseList
                }
            }
            .background(Color.mlcBackground)
            .navigationTitle("Case History")
            .searchable(text: $searchText, prompt: "Search by name or serial number")
        }
    }

    // MARK: - Filter Bar

    private var filterBar: some View {
        Picker("Filter", selection: $selectedFilter) {
            ForEach(CaseFilter.allCases, id: \.self) { filter in
                Text(filter.rawValue).tag(filter)
            }
        }
        .pickerStyle(.segmented)
    }

    // MARK: - Case List

    private var caseList: some View {
        List {
            ForEach(filteredCases) { mlcCase in
                NavigationLink(destination: CaseDetailView(mlcCase: mlcCase)) {
                    HistoryCaseRow(mlcCase: mlcCase)
                }
                .listRowBackground(Color.white)
                .listRowSeparator(.hidden)
                .listRowInsets(EdgeInsets(top: 5, leading: 20, bottom: 5, trailing: 20))
            }
            .onDelete(perform: deleteCases)
        }
        .listStyle(.plain)
        .scrollContentBackground(.hidden)
    }

    // MARK: - Empty State

    private var emptyState: some View {
        VStack(spacing: 20) {
            Spacer()

            ZStack {
                Circle()
                    .fill(Color.mlcLightBlue)
                    .frame(width: 100, height: 100)
                Image(systemName: "doc.text.magnifyingglass")
                    .font(.system(size: 40, weight: .light))
                    .foregroundColor(.mlcBlue.opacity(0.6))
            }

            Text(searchText.isEmpty ? "No cases yet" : "No matching cases")
                .font(.system(size: 20, weight: .semibold))
                .foregroundColor(.mlcNavy)

            Text(searchText.isEmpty
                 ? "Your documented MLC cases will appear here.\nStart a new case from the Home tab."
                 : "Try adjusting your search or filter criteria.")
                .font(.system(size: 15))
                .foregroundColor(.mlcTextSecondary)
                .multilineTextAlignment(.center)
                .lineSpacing(3)

            Spacer()
            Spacer()
        }
        .frame(maxWidth: .infinity)
        .padding(.horizontal, 40)
    }

    // MARK: - Delete

    private func deleteCases(offsets: IndexSet) {
        withAnimation {
            for index in offsets {
                let caseToDelete = filteredCases[index]
                modelContext.delete(caseToDelete)
            }
        }
    }

}

// MARK: - History Case Row

struct HistoryCaseRow: View {
    let mlcCase: MLCCase

    private var statusColor: Color {
        switch mlcCase.status {
        case .completed: return .mlcGreen
        case .analyzed: return .mlcBlue
        case .draft: return .mlcAmber
        }
    }

    private var statusIcon: String {
        switch mlcCase.status {
        case .completed: return "checkmark.circle.fill"
        case .analyzed: return "arrow.up.doc.fill"
        case .draft: return "pencil.circle.fill"
        }
    }

    private var displayName: String {
        mlcCase.patientName.isEmpty ? "Unnamed Patient" : mlcCase.patientName
    }

    var body: some View {
        HStack(spacing: 14) {
            // Status icon
            ZStack {
                RoundedRectangle(cornerRadius: 12)
                    .fill(statusColor.opacity(0.1))
                    .frame(width: 48, height: 48)
                Image(systemName: statusIcon)
                    .font(.system(size: 20, weight: .medium))
                    .foregroundColor(statusColor)
            }

            // Info
            VStack(alignment: .leading, spacing: 5) {
                Text(displayName)
                    .font(.system(size: 16, weight: .semibold))
                    .foregroundColor(.mlcNavy)
                    .lineLimit(1)

                Text(mlcCase.serialNumber)
                    .font(.system(size: 13, weight: .medium, design: .monospaced))
                    .foregroundColor(.mlcTextSecondary)

                HStack(spacing: 8) {
                    // Date
                    HStack(spacing: 4) {
                        Image(systemName: "calendar")
                            .font(.system(size: 10))
                        Text(mlcCase.createdAt, format: .dateTime.month(.abbreviated).day().year())
                            .font(.system(size: 12))
                    }
                    .foregroundColor(.mlcTextSecondary)

                    // Status tag
                    Text(mlcCase.status.displayName)
                        .font(.system(size: 11, weight: .medium))
                        .foregroundColor(.mlcBlue)
                        .padding(.horizontal, 7)
                        .padding(.vertical, 2)
                        .background(Color.mlcLightBlue)
                        .cornerRadius(5)
                }
            }

            Spacer()

            // Status badge
            VStack(spacing: 4) {
                Circle()
                    .fill(statusColor)
                    .frame(width: 8, height: 8)
                Text(mlcCase.status.displayName)
                    .font(.system(size: 11, weight: .medium))
                    .foregroundColor(statusColor)
            }
        }
        .padding(14)
        .background(Color.white)
        .cornerRadius(14)
        .shadow(color: Color.black.opacity(0.04), radius: 6, x: 0, y: 2)
    }
}

// MARK: - Preview

#Preview {
    HistoryView()
        .modelContainer(for: MLCCase.self, inMemory: true)
}
