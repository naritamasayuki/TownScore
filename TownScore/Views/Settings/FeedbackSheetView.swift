import SwiftUI

/// FormSubmit を用いた完全匿名フィードバック送信画面
/// - Note: 氏名・メールアドレス・位置情報などの個人情報は一切送信しません。
struct FeedbackSheetView: View {
    enum Category: String, CaseIterable, Identifiable {
        case featureRequest = "feature"
        case bugReport = "bug"
        case scoringData = "data"
        case other = "other"

        var id: String { rawValue }

        var localizedTitleKey: LocalizedStringKey {
            switch self {
            case .featureRequest: return "feedback.category.feature"
            case .bugReport: return "feedback.category.bug"
            case .scoringData: return "feedback.category.data"
            case .other: return "feedback.category.other"
            }
        }
    }

    @Environment(\.dismiss) private var dismiss
    @State private var selectedCategory: Category = .featureRequest
    @State private var messageText = ""
    @State private var isSending = false
    @State private var showSuccessAlert = false
    @State private var errorMessage: String?

    private static let endpointURL = URL(string: "https://formsubmit.co/ajax/doronko.narunaru@gmail.com")!

    var body: some View {
        Form {
            Section {
                Picker("feedback.category_label", selection: $selectedCategory) {
                    ForEach(Category.allCases) { category in
                        Text(category.localizedTitleKey).tag(category)
                    }
                }
            }

            Section("feedback.message_section") {
                TextEditor(text: $messageText)
                    .frame(minHeight: 140)
            }

            Section {
                Text("feedback.privacy_note")
                    .font(.caption)
                    .foregroundStyle(.secondary)
            }

            Section {
                Button {
                    Task { await submitFeedback() }
                } label: {
                    HStack {
                        Spacer()
                        if isSending {
                            ProgressView()
                        } else {
                            Label("feedback.submit_button", systemImage: "paperplane.fill")
                                .font(.headline)
                        }
                        Spacer()
                    }
                }
                .disabled(isSending || messageText.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty)
            }
        }
        .navigationTitle("feedback.nav_title")
        .navigationBarTitleDisplayMode(.inline)
        .alert("feedback.sent_title", isPresented: $showSuccessAlert) {
            Button("common.ok") {
                dismiss()
            }
        } message: {
            Text("feedback.sent_message")
        }
        .alert("common.error_title", isPresented: Binding(
            get: { errorMessage != nil },
            set: { if !$0 { errorMessage = nil } }
        )) {
            Button("common.ok", role: .cancel) { errorMessage = nil }
        } message: {
            Text(errorMessage ?? "")
        }
    }

    private func submitFeedback() async {
        let trimmed = messageText.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty else { return }

        isSending = true
        defer { isSending = false }

        let version = Bundle.main.infoDictionary?["CFBundleShortVersionString"] as? String ?? "1.0"
        let build = Bundle.main.infoDictionary?["CFBundleVersion"] as? String ?? "1"
        let osVersion = ProcessInfo.processInfo.operatingSystemVersionString
        let language = Locale.current.language.languageCode?.identifier ?? "unknown"

        let payload: [String: String] = [
            "_subject": "【あなたの街を採点します】匿名フィードバック (\(selectedCategory.rawValue))",
            "category": selectedCategory.rawValue,
            "message": trimmed,
            "app_version": "\(version) (\(build))",
            "os_version": osVersion,
            "locale": language
        ]

        var request = URLRequest(url: Self.endpointURL)
        request.httpMethod = "POST"
        request.setValue("application/json", forHTTPHeaderField: "Content-Type")
        request.setValue("application/json", forHTTPHeaderField: "Accept")
        request.timeoutInterval = 15

        do {
            request.httpBody = try JSONSerialization.data(withJSONObject: payload)
            let (_, response) = try await URLSession.shared.data(for: request)
            guard let http = response as? HTTPURLResponse, (200...299).contains(http.statusCode) else {
                errorMessage = String(localized: "feedback.error_send_failed")
                return
            }
            showSuccessAlert = true
        } catch {
            AppLogger.feedback.error("匿名フィードバック送信エラー: \(error.localizedDescription, privacy: .public)")
            errorMessage = String(localized: "feedback.error_send_failed")
        }
    }
}
