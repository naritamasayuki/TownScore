# App Store リリース前チェックリスト（TownScore）

## 1. Google AdMob 本番 ID への差し替え
1. [TownScore/Info.plist](TownScore/Info.plist) の `GADApplicationIdentifier` を本番の AdMob アプリ ID（`ca-app-pub-XXXXXXXXXXXXXXXX~YYYYYYYYYY`）に差し替える。
2. [TownScore/Services/AdMobConfiguration.swift](TownScore/Services/AdMobConfiguration.swift) の以下 3 定数に本番広告ユニット ID を設定する：
   - `productionBannerUnitID`
   - `productionInterstitialUnitID`
   - `productionRewardedUnitID`

## 2. プライバシーポリシー公開 URL
- [docs/privacy-policy.html](docs/privacy-policy.html) を GitHub Pages 等で公開し、App Store Connect の「プライバシーポリシー URL」に設定する。

## 3. App Store Connect「App のプライバシー」申告ガイド
Google Mobile Ads SDK を組み込んでいるため、App Store Connect 上で以下を申告してください：
- **データ収集**: 「はい、このAppからデータを収集します」
- **収集するデータ項目（第三者広告 / Google AdMob）**:
  - **位置情報（おおよその位置情報）**: App の機能（周辺採点）・第三者広告
  - **ID（デバイス ID）**: 第三者広告・トラッキング（ATT 許可時）
  - **使用状況データ（広告データ）**: 第三者広告・アナリティクス
  - **診断（クラッシュデータ等）**: App の機能

## 4. Amazon アソシエイト登録
- アプリ公開後、Amazon アソシエイト・セントラル管理画面へ App Store の公開 URL を追加登録してください（共通タグ `shirokumacamp-22` 使用済み）。
