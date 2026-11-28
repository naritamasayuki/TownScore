import SwiftUI
import SwiftData

/// 過去に保存した街の採点履歴一覧画面
struct HistoryView: View {
    enum SortOption: String, CaseIterable, Identifiable {
        case dateDesc
        case scoreDesc

        var id: String { rawValue }

        var localizedTitle: String {
            switch self {
            case .dateDesc: return String(localized: "history.sort.newest")
            case .scoreDesc: return String(localized: "history.sort.highest_score")
            }
        }
    }

    @Environment(\.modelContext) private var modelContext
    @Query(sort: \TownScoreRecord.createdAt, order: .reverse) private var records: [TownScoreRecord]

    @State private var sortOption: SortOption = .dateDesc
    @State private var selectedResult: TownScoringResult?

    private var sortedRecords: [TownScoreRecord] {
        switch sortOption {
        case .dateDesc:
            return records.sorted { $0.createdAt > $1.createdAt }
        case .scoreDesc:
            return records.sorted { $0.totalScore > $1.totalScore }
        }
    }

    var body: some View {
        NavigationStack {
            VStack(spacing: 0) {
                if records.isEmpty {
                    ContentUnavailableView(
                        "history.empty.title",
                        systemImage: "bookmark.slash",
                        description: Text("history.empty.description")
                    )
                    .frame(maxHeight: .infinity)
                } else {
                    List {
                        ForEach(sortedRecords) { record in
                            Button {
                                selectedResult = record.toScoringResult()
                            } label: {
                                HistoryRowView(record: record)
                            }
                            .buttonStyle(.plain)
                        }
                        .onDelete(perform: deleteRecords)
                    }
                    .listStyle(.insetGrouped)
                }

                // 誤タップ防止の余白（16pt）
                Spacer().frame(height: 16)
                AdBannerContainerView()
            }
            .navigationTitle("tab.history")
            .toolbar {
                ToolbarItem(placement: .topBarTrailing) {
                    Picker("history.sort.label", selection: $sortOption) {
                        ForEach(SortOption.allCases) { option in
                            Text(option.localizedTitle).tag(option)
                        }
                    }
                }
            }
            .sheet(item: $selectedResult) { result in
                ScoreResultModalView(result: result) {}
            }
        }
    }

    private func deleteRecords(at offsets: IndexSet) {
        let targets = offsets.map { sortedRecords[$0] }
        for target in targets {
            modelContext.delete(target)
        }
        do {
            try modelContext.save()
        } catch {
            AppLogger.storage.error("履歴削除に失敗しました: \(error.localizedDescription, privacy: .public)")
        }
    }
}

private struct HistoryRowView: View {
    let record: TownScoreRecord

    var body: some View {
        HStack(spacing: 12) {
            VStack {
                Text("\(record.totalScore)")
                    .font(.title2.bold().monospacedDigit())
                    .foregroundStyle(.tint)
                Text(record.rankRawValue)
                    .font(.caption2.bold())
                    .padding(.horizontal, 6)
                    .padding(.vertical, 2)
                    .background(Color.accentColor.opacity(0.15), in: Capsule())
            }
            .frame(width: 52)

            VStack(alignment: .leading, spacing: 4) {
                Text(record.displayAreaName)
                    .font(.headline)
                Text(record.nickname)
                    .font(.caption)
                    .foregroundStyle(.secondary)
                    .lineLimit(1)
                Text(record.createdAt, format: .dateTime.year().month().day().hour().minute())
                    .font(.caption2)
                    .foregroundStyle(.tertiary)
            }
            Spacer()
            Image(systemName: "chevron.right")
                .font(.caption)
                .foregroundStyle(.tertiary)
        }
        .padding(.vertical, 4)
    }
}
