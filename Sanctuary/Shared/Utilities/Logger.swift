import Foundation
import OSLog

/// Application logger
enum Log {
    /// Subsystem for all logs
    private static let subsystem = "com.sanctuary.wallet"

    /// Loggers for different categories
    static let network = Logger(subsystem: subsystem, category: "Network")
    static let security = Logger(subsystem: subsystem, category: "Security")
    static let auth = Logger(subsystem: subsystem, category: "Auth")
    static let wallet = Logger(subsystem: subsystem, category: "Wallet")
    static let transaction = Logger(subsystem: subsystem, category: "Transaction")
    static let ui = Logger(subsystem: subsystem, category: "UI")
    static let general = Logger(subsystem: subsystem, category: "General")

    // MARK: - Convenience Methods

    /// Log debug message
    static func debug(_ message: String, category: Logger = general) {
        #if DEBUG
        category.debug("\(message)")
        #endif
    }

    /// Log info message
    static func info(_ message: String, category: Logger = general) {
        category.info("\(message)")
    }

    /// Log warning message
    static func warning(_ message: String, category: Logger = general) {
        category.warning("\(message)")
    }

    /// Log error message
    static func error(_ message: String, category: Logger = general) {
        category.error("\(message)")
    }

    /// Log error with Error object
    static func error(_ error: Error, message: String? = nil, category: Logger = general) {
        if let message {
            category.error("\(message): \(error.localizedDescription)")
        } else {
            category.error("\(error.localizedDescription)")
        }
    }

    /// Log critical/fault message
    static func critical(_ message: String, category: Logger = general) {
        category.critical("\(message)")
    }
}

// MARK: - Debug Only Logging

#if DEBUG
extension Log {
    /// Print to console (debug only)
    static func print(_ items: Any..., separator: String = " ", terminator: String = "\n") {
        let message = items.map { String(describing: $0) }.joined(separator: separator)
        Swift.print("[Sanctuary] \(message)", terminator: terminator)
    }

    /// Dump object (debug only)
    static func dump<T>(_ value: T, name: String? = nil) {
        if let name {
            Swift.print("[Sanctuary] \(name):")
        }
        Swift.dump(value)
    }
}
#endif
