import SwiftUI
import AppTrackingTransparency

/// 出典明記・免責事項・プライバシー設定を案内するシート
struct SettingsSheetView: View {
    @Environment(\.dismiss) private var dismiss
    @Environment(\.openURL) private var openURL

    var body: some View {
        NavigationStack {
            List {
                Section("settings.section.sources") {
                    VStack(alignment: .leading, spacing: 6) {
                        Text("settings.source.mlit_title")
                            .font(.subheadline.bold())
                        Text("settings.source.mlit_desc")
                            .font(.caption)
                            .foregroundStyle(.secondary)
                    }
                    .padding(.vertical, 4)

                    VStack(alignment: .leading, spacing: 6) {
                        Text("settings.source.gsi_title")
                            .font(.subheadline.bold())
                        Text("settings.source.gsi_desc")
                            .font(.caption)
                            .foregroundStyle(.secondary)
                    }
                    .padding(.vertical, 4)
                }

                Section("settings.section.disclaimer") {
                    Text("disclaimer.full")
                        .font(.caption)
                        .foregroundStyle(.secondary)
                        .padding(.vertical, 4)
                }

                Section("settings.section.privacy") {
                    NavigationLink {
                        PrivacyPolicyView()
                    } label: {
                        Label("privacy.nav_title", systemImage: "doc.text.fill")
                    }

                    Button {
                        if let url = URL(string: UIApplication.openSettingsURLString) {
                            openURL(url)
                        }
                    } label: {
                        Label("settings.open_ios_privacy", systemImage: "hand.raised.fill")
                    }

                    Text("settings.att_note")
                        .font(.caption)
                        .foregroundStyle(.secondary)
                }

                Section("settings.section.app_info") {
                    LabeledContent("settings.version", value: appVersionText)
                }
            }
            .navigationTitle("settings.title")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .topBarTrailing) {
                    Button("common.close") {
                        dismiss()
                    }
                }
            }
        }
    }

    private var appVersionText: String {
        let version = Bundle.main.infoDictionary?["CFBundleShortVersionString"] as? String ?? "1.0"
        let build = Bundle.main.infoDictionary?["CFBundleVersion"] as? String ?? "1"
        return "\(version) (\(build))"
    }
}
