import SwiftUI
import StoreKit

/// Pro プラン（広告非表示・採点＆比較無制限）の購入・復元シート
struct ProUpgradeSheetView: View {
    @Environment(\.dismiss) private var dismiss
    @State private var storeService = StoreService.shared

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(spacing: 20) {
                    headerBanner
                    benefitsCard
                    purchaseActionSection
                }
                .padding()
            }
            .background(Color(.systemGroupedBackground))
            .navigationTitle("pro.nav_title")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .topBarTrailing) {
                    Button("common.close") {
                        dismiss()
                    }
                }
            }
            .task {
                if storeService.proProduct == nil {
                    await storeService.loadProducts()
                }
            }
            .alert("common.error_title", isPresented: Binding(
                get: { storeService.errorMessage != nil },
                set: { if !$0 { storeService.errorMessage = nil } }
            )) {
                Button("common.ok", role: .cancel) {
                    storeService.errorMessage = nil
                }
            } message: {
                Text(storeService.errorMessage ?? "")
            }
        }
    }

    private var headerBanner: some View {
        VStack(spacing: 10) {
            Image(systemName: storeService.isProUnlocked ? "checkmark.seal.fill" : "crown.fill")
                .font(.system(size: 46))
                .foregroundStyle(storeService.isProUnlocked ? .green : .orange)

            Text(storeService.isProUnlocked ? "pro.status.active_title" : "pro.header.title")
                .font(.title2.bold())
                .multilineTextAlignment(.center)

            Text(storeService.isProUnlocked ? "pro.status.active_subtitle" : "pro.header.subtitle")
                .font(.subheadline)
                .foregroundStyle(.secondary)
                .multilineTextAlignment(.center)
        }
        .padding(22)
        .frame(maxWidth: .infinity)
        .background(Color(.secondarySystemGroupedBackground), in: RoundedRectangle(cornerRadius: 18))
    }

    private var benefitsCard: some View {
        VStack(alignment: .leading, spacing: 14) {
            Text("pro.benefits.title")
                .font(.headline)

            benefitRow(
                symbol: "eye.slash.fill",
                color: .indigo,
                titleKey: "pro.benefit.no_ads_title",
                descKey: "pro.benefit.no_ads_desc"
            )
            Divider()
            benefitRow(
                symbol: "infinity",
                color: .blue,
                titleKey: "pro.benefit.unlimited_scoring_title",
                descKey: "pro.benefit.unlimited_scoring_desc"
            )
            Divider()
            benefitRow(
                symbol: "arrow.left.arrow.right.circle.fill",
                color: .orange,
                titleKey: "pro.benefit.unlimited_comparison_title",
                descKey: "pro.benefit.unlimited_comparison_desc"
            )
        }
        .padding(18)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(Color(.secondarySystemGroupedBackground), in: RoundedRectangle(cornerRadius: 18))
    }

    private func benefitRow(
        symbol: String,
        color: Color,
        titleKey: LocalizedStringKey,
        descKey: LocalizedStringKey
    ) -> some View {
        HStack(alignment: .top, spacing: 12) {
            Image(systemName: symbol)
                .font(.title3)
                .foregroundStyle(color)
                .frame(width: 28)

            VStack(alignment: .leading, spacing: 3) {
                Text(titleKey)
                    .font(.subheadline.bold())
                Text(descKey)
                    .font(.caption)
                    .foregroundStyle(.secondary)
            }
        }
    }

    private var purchaseActionSection: some View {
        VStack(spacing: 12) {
            if storeService.isProUnlocked {
                Label("pro.status.unlocked_badge", systemImage: "checkmark.circle.fill")
                    .font(.headline)
                    .foregroundStyle(.green)
                    .padding(.vertical, 10)
            } else {
                Button {
                    Task {
                        let purchased = await storeService.purchasePro()
                        if purchased {
                            dismiss()
                        }
                    }
                } label: {
                    HStack {
                        if storeService.isPurchasing {
                            ProgressView()
                                .tint(.white)
                        } else {
                            if let product = storeService.proProduct {
                                Text(String(format: String(localized: "pro.button.buy_with_price"), product.displayPrice))
                            } else {
                                Text("pro.button.buy_default")
                            }
                        }
                    }
                    .font(.headline)
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, 14)
                }
                .buttonStyle(.borderedProminent)
                .disabled(storeService.isPurchasing || storeService.isLoadingProduct)

                Text("pro.purchase.one_time_note")
                    .font(.caption2)
                    .foregroundStyle(.secondary)
            }

            Button {
                Task {
                    await storeService.restorePurchases()
                }
            } label: {
                Text("pro.button.restore")
                    .font(.subheadline)
            }
            .disabled(storeService.isPurchasing)
            .padding(.top, 4)
        }
    }
}
