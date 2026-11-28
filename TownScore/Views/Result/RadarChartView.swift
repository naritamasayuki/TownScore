import SwiftUI

/// 5項目スコアを可視化するカスタムレーダーチャート（2エリア重ね合わせ対応）
struct RadarChartView: View {
    let details: [CategoryScoreDetail]
    var accentColor: Color = .accentColor
    var secondaryDetails: [CategoryScoreDetail]? = nil
    var secondaryColor: Color = .orange

    private var orderedCategories: [ScoreCategory] {
        ScoreCategory.allCases
    }

    var body: some View {
        GeometryReader { geometry in
            let size = min(geometry.size.width, geometry.size.height)
            let center = CGPoint(x: geometry.size.width / 2, y: geometry.size.height / 2)
            let radius = size * 0.34

            ZStack {
                // 同心五角形グリッド（20点 / 15点 / 10点 / 5点）
                ForEach([0.25, 0.5, 0.75, 1.0], id: \.self) { ratio in
                    PolygonShape(sides: orderedCategories.count, scale: ratio)
                        .stroke(Color.secondary.opacity(0.25), lineWidth: 1)
                        .frame(width: radius * 2, height: radius * 2)
                }

                // 放射線
                ForEach(0..<orderedCategories.count, id: \.self) { index in
                    Path { path in
                        let angle = angleForIndex(index)
                        let end = point(center: center, radius: radius, angle: angle)
                        path.move(to: center)
                        path.addLine(to: end)
                    }
                    .stroke(Color.secondary.opacity(0.25), lineWidth: 1)
                }

                // スコア多角形
                ScorePolygonShape(
                    ratios: orderedCategories.map { category in
                        let score = details.first(where: { $0.category == category })?.score ?? 0
                        return Double(score) / Double(ScoreCategory.maxScorePerCategory)
                    }
                )
                .fill(accentColor.opacity(0.28))
                .frame(width: radius * 2, height: radius * 2)

                ScorePolygonShape(
                    ratios: orderedCategories.map { category in
                        let score = details.first(where: { $0.category == category })?.score ?? 0
                        return Double(score) / Double(ScoreCategory.maxScorePerCategory)
                    }
                )
                .stroke(accentColor, lineWidth: 2.5)
                .frame(width: radius * 2, height: radius * 2)

                // 比較対象のスコア多角形（重ね合わせ表示）
                if let secondaryDetails {
                    ScorePolygonShape(
                        ratios: orderedCategories.map { category in
                            let score = secondaryDetails.first(where: { $0.category == category })?.score ?? 0
                            return Double(score) / Double(ScoreCategory.maxScorePerCategory)
                        }
                    )
                    .fill(secondaryColor.opacity(0.22))
                    .frame(width: radius * 2, height: radius * 2)

                    ScorePolygonShape(
                        ratios: orderedCategories.map { category in
                            let score = secondaryDetails.first(where: { $0.category == category })?.score ?? 0
                            return Double(score) / Double(ScoreCategory.maxScorePerCategory)
                        }
                    )
                    .stroke(secondaryColor, style: StrokeStyle(lineWidth: 2.0, dash: [5, 3]))
                    .frame(width: radius * 2, height: radius * 2)
                }

                // 各頂点のラベル＋点数
                ForEach(Array(orderedCategories.enumerated()), id: \.element.id) { index, category in
                    let angle = angleForIndex(index)
                    let labelPoint = point(center: center, radius: radius * 1.24, angle: angle)
                    let score = details.first(where: { $0.category == category })?.score ?? 0

                    VStack(spacing: 1) {
                        Text(category.localizedShortTitle)
                            .font(.caption2.bold())
                            .foregroundStyle(.primary)
                        Text("\(score)/20")
                            .font(.caption2.monospacedDigit())
                            .foregroundStyle(.secondary)
                    }
                    .position(labelPoint)
                }
            }
        }
        .aspectRatio(1, contentMode: .fit)
    }

    private func angleForIndex(_ index: Int) -> Double {
        let step = (2.0 * .pi) / Double(orderedCategories.count)
        return -(.pi / 2.0) + step * Double(index)
    }

    private func point(center: CGPoint, radius: CGFloat, angle: Double) -> CGPoint {
        CGPoint(
            x: center.x + radius * CGFloat(cos(angle)),
            y: center.y + radius * CGFloat(sin(angle))
        )
    }
}

private struct PolygonShape: Shape {
    let sides: Int
    let scale: Double

    func path(in rect: CGRect) -> Path {
        var path = Path()
        let center = CGPoint(x: rect.midX, y: rect.midY)
        let radius = min(rect.width, rect.height) / 2 * scale
        let step = (2.0 * .pi) / Double(sides)

        for i in 0..<sides {
            let angle = -(.pi / 2.0) + step * Double(i)
            let pt = CGPoint(
                x: center.x + radius * CGFloat(cos(angle)),
                y: center.y + radius * CGFloat(sin(angle))
            )
            if i == 0 {
                path.move(to: pt)
            } else {
                path.addLine(to: pt)
            }
        }
        path.closeSubpath()
        return path
    }
}

private struct ScorePolygonShape: Shape {
    let ratios: [Double]

    func path(in rect: CGRect) -> Path {
        var path = Path()
        guard !ratios.isEmpty else { return path }
        let center = CGPoint(x: rect.midX, y: rect.midY)
        let maxRadius = min(rect.width, rect.height) / 2
        let step = (2.0 * .pi) / Double(ratios.count)

        for (i, ratio) in ratios.enumerated() {
            let clamped = max(0.05, min(1.0, ratio))
            let angle = -(.pi / 2.0) + step * Double(i)
            let r = maxRadius * clamped
            let pt = CGPoint(
                x: center.x + r * CGFloat(cos(angle)),
                y: center.y + r * CGFloat(sin(angle))
            )
            if i == 0 {
                path.move(to: pt)
            } else {
                path.addLine(to: pt)
            }
        }
        path.closeSubpath()
        return path
    }
}
