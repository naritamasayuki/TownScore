import SwiftUI
import AppTrackingTransparency

/// 出典明記・免責事項・プライバシー設定を案内するシート
struct SettingsSheetView: View {
    @Environment(\.dismiss) private var dismiss
    @Environment(\.openURL) private var openURL
    @State private var storeService = StoreService.shared
    @State private var showProUpgradeSheet = false

    var body: some View {
        NavigationStack {
            List {
                Section("settings.section.pro") {
                    if storeService.isProUnlocked {
                        Label("pro.status.unlocked_badge", systemImage: "checkmark.seal.fill")
                            .foregroundStyle(.green)
                    } else {
                        Button {
                            showProUpgradeSheet = true
                        } label: {
                            HStack {
                                Label("settings.pro_upgrade", systemImage: "crown.fill")
                                    .foregroundStyle(.orange)
                                Spacer()
                                if let product = storeService.proProduct {
                                    Text(product.displayPrice)
                                        .font(.caption.bold())
                                        .foregroundStyle(.secondary)
                                }
                            }
                        }
                    }

                    Button {
                        Task {
                            await storeService.restorePurchases()
                        }
                    } label: {
                        Label("pro.button.restore", systemImage: "arrow.clockwise")
                    }
                    .disabled(storeService.isPurchasing)
                }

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
                    NavigationLink {
                        FeedbackSheetView()
                    } label: {
                        Label("feedback.nav_title", systemImage: "bubble.left.and.exclamationmark.bubble.right.fill")
                    }

                    LabeledContent("settings.version", value: appVersionText)
                }
            }
            .sheet(isPresented: $showProUpgradeSheet) {
                ProUpgradeSheetView()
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
