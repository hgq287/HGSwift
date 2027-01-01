import Foundation
import os

/// Log categories used to filter output in Console.app and Xcode.
public enum LogCategory: String, Sendable {
    case app
    case analytics
    case auth
    case network
    case storage
    case ui
}

/// Lightweight structured logger backed by Apple's unified logging system.
public struct AppLogger: Sendable {
    private let subsystem: String
    private let category: LogCategory

    public init(subsystem: String = "com.hgswift.MultiPlatformApp", category: LogCategory) {
        self.subsystem = subsystem
        self.category = category
    }

    private var logger: Logger {
        Logger(subsystem: subsystem, category: category.rawValue)
    }

    public func debug(_ message: String) {
        logger.debug("\(message, privacy: .public)")
    }

    public func info(_ message: String) {
        logger.info("\(message, privacy: .public)")
    }

    public func warning(_ message: String) {
        logger.warning("\(message, privacy: .public)")
    }

    public func error(_ message: String) {
        logger.error("\(message, privacy: .public)")
    }
}
