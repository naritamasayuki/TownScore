import SwiftUI

/// アプリ内で閲覧できるプライバシーポリシー画面（多言語対応）
struct PrivacyPolicyView: View {
    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 18) {
                sectionBlock(
                    title: "privacy.section1.title",
                    body: "privacy.section1.body"
                )
                sectionBlock(
                    title: "privacy.section2.title",
                    body: "privacy.section2.body"
                )
                sectionBlock(
                    title: "privacy.section3.title",
                    body: "privacy.section3.body"
                )
                sectionBlock(
                    title: "privacy.section4.title",
                    body: "privacy.section4.body"
                )
            }
            .padding()
        }
        .background(Color(.systemGroupedBackground))
        .navigationTitle("privacy.nav_title")
        .navigationBarTitleDisplayMode(.inline)
    }

    private func sectionBlock(title: LocalizedStringKey, body: LocalizedStringKey) -> some View {
        VStack(alignment: .leading, spacing: 6) {
            Text(title)
                .font(.headline)
            Text(body)
                .font(.subheadline)
                .foregroundStyle(.secondary)
        }
        .padding(14)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(Color(.secondarySystemGroupedBackground), in: RoundedRectangle(cornerRadius: 14))
    }
}
