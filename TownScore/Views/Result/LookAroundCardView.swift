import SwiftUI
import MapKit

/// Apple Look Around（360°ストリートビュー）プレビューカード
struct LookAroundCardView: View {
    let coordinate: CLLocationCoordinate2D

    @State private var scene: MKLookAroundScene?
    @State private var isLoading = true

    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            HStack {
                Label("result.look_around_title", systemImage: "binoculars.fill")
                    .font(.headline)
                Spacer()
                if scene != nil {
                    Text("result.look_around_hint")
                        .font(.caption2)
                        .foregroundStyle(.secondary)
                }
            }

            if isLoading {
                HStack(spacing: 8) {
                    ProgressView()
                    Text("result.look_around_loading")
                        .font(.caption)
                        .foregroundStyle(.secondary)
                }
                .frame(maxWidth: .infinity, minHeight: 110)
                .background(Color(.tertiarySystemGroupedBackground), in: RoundedRectangle(cornerRadius: 12))
            } else if let scene {
                LookAroundPreview(initialScene: scene)
                    .frame(height: 170)
                    .clipShape(RoundedRectangle(cornerRadius: 12))
            } else {
                Label("result.look_around_unavailable", systemImage: "eye.slash")
                    .font(.caption)
                    .foregroundStyle(.secondary)
                    .frame(maxWidth: .infinity, minHeight: 56)
                    .background(Color(.tertiarySystemGroupedBackground), in: RoundedRectangle(cornerRadius: 12))
            }
        }
        .padding(16)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(Color(.secondarySystemGroupedBackground), in: RoundedRectangle(cornerRadius: 18))
        .task(id: "\(coordinate.latitude),\(coordinate.longitude)") {
            await loadLookAroundScene()
        }
    }

    private func loadLookAroundScene() async {
        isLoading = true
        defer { isLoading = false }

        let request = MKLookAroundSceneRequest(coordinate: coordinate)
        do {
            scene = try await request.scene
        } catch {
            scene = nil
        }
    }
}
