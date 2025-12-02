//
//  Logger.swift
//  HighlightReels
//
//  Created by Abhi Gaddipati on 12/1/25.
//

import Foundation
import OSLog

/// Production-ready logging utility
enum AppLogger {
    private static let subsystem = Bundle.main.bundleIdentifier ?? "com.highlightreel"
    
    static let auth = Logger(subsystem: subsystem, category: "auth")
    static let reel = Logger(subsystem: subsystem, category: "reel")
    static let network = Logger(subsystem: subsystem, category: "network")
    static let permissions = Logger(subsystem: subsystem, category: "permissions")
    static let general = Logger(subsystem: subsystem, category: "general")
    
    static func logError(_ error: Error, category: Logger, context: String = "") {
        category.error("\(context): \(error.localizedDescription)")
    }
    
    static func logInfo(_ message: String, category: Logger) {
        category.info("\(message)")
    }
}

