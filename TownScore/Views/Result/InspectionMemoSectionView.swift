import SwiftUI
import CoreLocation
import SwiftData
import Observation

/// 端末のコンパス方位をリアルタイム取得するヘルパー
@MainActor
@Observable
final class CompassHeadingProvider: NSObject, CLLocationManagerDelegate {
    private let manager = CLLocationManager()
    var headingDegrees: Double?

    override init() {
        super.init()
        manager.delegate = self
    }

    func start() {
        guard CLLocationManager.headingAvailable() else { return }
        manager.startUpdatingHeading()
    }

    func stop() {
        manager.stopUpdatingHeading()
    }

    var cardinalDirectionLabel: String {
        guard let degrees = headingDegrees else {
            return String(localized: "memo.compass_unavailable")
        }
        return Self.cardinalLabel(for: degrees)
    }

    static func cardinalLabel(for degrees: Double) -> String {
        let normalized = (degrees.truncatingRemainder(dividingBy: 360) + 360).truncatingRemainder(dividingBy: 360)
        switch normalized {
        case 22.5..<67.5: return String(localized: "direction.ne")
        case 67.5..<112.5: return String(localized: "direction.e")
        case 112.5..<157.5: return String(localized: "direction.se")
        case 157.5..<202.5: return String(localized: "direction.s")
        case 202.5..<247.5: return String(localized: "direction.sw")
        case 247.5..<292.5: return String(localized: "direction.w")
        case 292.5..<337.5: return String(localized: "direction.nw")
        default: return String(localized: "direction.n")
        }
    }

    nonisolated func locationManager(_ manager: CLLocationManager, didUpdateHeading newHeading: CLHeading) {
        let deg = newHeading.magneticHeading
        Task { @MainActor in
            self.headingDegrees = deg
        }
    }
}

/// 採点結果に紐づける内見メモ・方角コンパス入力カード
struct InspectionMemoSectionView: View {
    let result: TownScoringResult
    @Environment(\.modelContext) private var modelContext

    @State private var memoText: String = ""
    @State private var facingDirection: String = ""
    @State private var compass = CompassHeadingProvider()
    @State private var isSavedMessageVisible = false

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack {
                Label("memo.section_title", systemImage: "note.text")
                    .font(.headline)
                Spacer()
                if isSavedMessageVisible {
                    Text("memo.saved_badge")
                        .font(.caption2.bold())
                        .foregroundStyle(.green)
                }
            }

            HStack(spacing: 8) {
                TextField("memo.direction_placeholder", text: $facingDirection)
                    .textFieldStyle(.roundedBorder)

                Button {
                    facingDirection = compass.cardinalDirectionLabel
                } label: {
                    Label("memo.use_compass", systemImage: "safari.fill")
                        .font(.caption.bold())
                }
                .buttonStyle(.bordered)
            }

            TextField("memo.notes_placeholder", text: $memoText, axis: .vertical)
                .lineLimit(3...5)
                .textFieldStyle(.roundedBorder)

            Button {
                saveMemoToRecord()
            } label: {
                Text("memo.save_button")
                    .font(.subheadline.bold())
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, 8)
            }
            .buttonStyle(.bordered)
        }
        .padding(16)
        .background(Color(.secondarySystemGroupedBackground), in: RoundedRectangle(cornerRadius: 18))
        .onAppear {
            compass.start()
            loadExistingMemo()
        }
        .onDisappear {
            compass.stop()
        }
    }

    private func loadExistingMemo() {
        let targetID = result.id
        let descriptor = FetchDescriptor<TownScoreRecord>(
            predicate: #Predicate { $0.id == targetID }
        )
        if let record = try? modelContext.fetch(descriptor).first {
            memoText = record.inspectionMemo
            facingDirection = record.facingDirection
        }
    }

    private func saveMemoToRecord() {
        let targetID = result.id
        let descriptor = FetchDescriptor<TownScoreRecord>(
            predicate: #Predicate { $0.id == targetID }
        )
        do {
            if let existing = try modelContext.fetch(descriptor).first {
                existing.inspectionMemo = memoText
                existing.facingDirection = facingDirection
            } else {
                let newRecord = TownScoreRecord(from: result)
                newRecord.inspectionMemo = memoText
                newRecord.facingDirection = facingDirection
                modelContext.insert(newRecord)
            }
            try modelContext.save()
            isSavedMessageVisible = true
        } catch {
            AppLogger.storage.error("内見メモの保存に失敗しました: \(error.localizedDescription, privacy: .public)")
        }
    }
}
