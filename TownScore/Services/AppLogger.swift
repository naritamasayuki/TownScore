import Foundation
import os

/// アプリ全体で使用する統一ロガー
enum AppLogger {
    private static let subsystem = Bundle.main.bundleIdentifier ?? "com.naritamasayuki.townscore"

    static let scoring = Logger(subsystem: subsystem, category: "scoring")
    static let hazard = Logger(subsystem: subsystem, category: "hazard")
    static let location = Logger(subsystem: subsystem, category: "location")
    static let ads = Logger(subsystem: subsystem, category: "ads")
    static let storage = Logger(subsystem: subsystem, category: "storage")
    static let feedback = Logger(subsystem: subsystem, category: "feedback")
}
