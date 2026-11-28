import SwiftUI

/// 初回起動時オンボーディング画面（ATT ダイアログ表示前の適切な導線）
struct OnboardingView: View {
    let onComplete: () -> Void

    var body: some View {
        VStack(spacing: 24) {
            Spacer()

            Image(systemName: "map.circle.fill")
                .font(.system(size: 72))
                .foregroundStyle(.tint)

            VStack(spacing: 10) {
                Text("app.title")
                    .font(.title.bold())
                    .multilineTextAlignment(.center)
                Text("onboarding.subtitle")
                    .font(.subheadline)
                    .foregroundStyle(.secondary)
                    .multilineTextAlignment(.center)
            }

            VStack(alignment: .leading, spacing: 14) {
                featureRow(
                    icon: "chart.pie.fill",
                    title: "onboarding.feature1.title",
                    desc: "onboarding.feature1.desc"
                )
                featureRow(
                    icon: "shield.lefthalf.filled",
                    title: "onboarding.feature2.title",
                    desc: "onboarding.feature2.desc"
                )
                featureRow(
                    icon: "hand.raised.fill",
                    title: "onboarding.feature3.title",
                    desc: "onboarding.feature3.desc"
                )
            }
            .padding(18)
            .background(Color(.secondarySystemGroupedBackground), in: RoundedRectangle(cornerRadius: 16))

            Spacer()

            Button {
                Task {
                    await AdMobService.shared.requestTrackingAuthorizationIfNeeded()
                    onComplete()
                }
            } label: {
                Text("onboarding.start_button")
                    .font(.headline)
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, 14)
            }
            .buttonStyle(.borderedProminent)
        }
        .padding(24)
        .background(Color(.systemGroupedBackground))
    }

    private func featureRow(icon: String, title: LocalizedStringKey, desc: LocalizedStringKey) -> some View {
        HStack(alignment: .top, spacing: 12) {
            Image(systemName: icon)
                .font(.title3)
                .foregroundStyle(.tint)
                .frame(width: 28)
            VStack(alignment: .leading, spacing: 2) {
                Text(title)
                    .font(.subheadline.bold())
                Text(desc)
                    .font(.caption)
                    .foregroundStyle(.secondary)
            }
        }
    }
}
