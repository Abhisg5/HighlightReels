//
//  ReelConfig.swift
//  HighlightReels
//
//  Created by Abhi Gaddipati on 12/1/25.
//

import Foundation

/// Configuration for generating a highlight reel
struct ReelConfig: Codable {
    let duration: Duration
    let vibe: Vibe
    let dateRange: DateRange
    
    enum Duration: Int, Codable, CaseIterable, Identifiable {
        case short = 15
        case medium = 30
        case long = 45
        
        var id: Int { rawValue }
        
        var displayName: String {
            "\(rawValue)s"
        }
        
        var timeInterval: TimeInterval {
            TimeInterval(rawValue)
        }
    }
    
    enum Vibe: String, Codable, CaseIterable, Identifiable {
        case playful
        case cinematic
        case motivational
        
        var id: String { rawValue }
        
        var displayName: String {
            rawValue.capitalized
        }
    }
    
    struct DateRange: Codable {
        let start: Date
        let end: Date
        
        static func last7Days() -> DateRange {
            let end = Date()
            let start = Calendar.current.date(byAdding: .day, value: -7, to: end) ?? end
            return DateRange(start: start, end: end)
        }
    }
    
    init(
        duration: Duration = .medium,
        vibe: Vibe = .playful,
        dateRange: DateRange = .last7Days()
    ) {
        self.duration = duration
        self.vibe = vibe
        self.dateRange = dateRange
    }
}

