//
//  ErrorTypes.swift
//  HighlightReels
//
//  Created by Abhi Gaddipati on 12/1/25.
//

import Foundation

/// App-specific error types
enum HighlightReelsError: LocalizedError {
    case permissionDenied(String)
    case noMediaFound
    case videoCompositionFailed(String)
    case aiServiceError(String)
    case exportFailed(String)
    
    var errorDescription: String? {
        switch self {
        case .permissionDenied(let service):
            return "Permission denied for \(service). Please enable it in Settings."
        case .noMediaFound:
            return "No photos or videos found in the selected time range."
        case .videoCompositionFailed(let reason):
            return "Failed to create video: \(reason)"
        case .aiServiceError(let reason):
            return "AI service error: \(reason)"
        case .exportFailed(let reason):
            return "Failed to export video: \(reason)"
        }
    }
}

