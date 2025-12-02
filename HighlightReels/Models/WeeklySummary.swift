//
//  WeeklySummary.swift
//  HighlightReels
//
//  Created by Abhi Gaddipati on 12/1/25.
//

import Foundation

/// Aggregated summary of the user's week for AI narrative generation
struct WeeklySummary: Codable {
    let dateRange: DateRange
    let photoCount: Int
    let videoCount: Int
    let screenshotCount: Int
    let totalMediaCount: Int
    
    // Health metrics
    let avgSteps: Double?
    let workoutCount: Int
    let workoutTypes: [String] // e.g., ["Running", "Yoga"]
    
    // Calendar events
    let headlineEvents: [CalendarEvent]
    
    // Theme/cluster breakdown
    let highlightsByTheme: [String: Int] // e.g., ["gym": 5, "food": 3]
    
    struct DateRange: Codable {
        let start: Date
        let end: Date
    }
    
    struct CalendarEvent: Codable {
        let title: String
        let date: Date
        let location: String?
    }
    
    init(
        dateRange: DateRange,
        photoCount: Int = 0,
        videoCount: Int = 0,
        screenshotCount: Int = 0,
        avgSteps: Double? = nil,
        workoutCount: Int = 0,
        workoutTypes: [String] = [],
        headlineEvents: [CalendarEvent] = [],
        highlightsByTheme: [String: Int] = [:]
    ) {
        self.dateRange = dateRange
        self.photoCount = photoCount
        self.videoCount = videoCount
        self.screenshotCount = screenshotCount
        self.totalMediaCount = photoCount + videoCount + screenshotCount
        self.avgSteps = avgSteps
        self.workoutCount = workoutCount
        self.workoutTypes = workoutTypes
        self.headlineEvents = headlineEvents
        self.highlightsByTheme = highlightsByTheme
    }
}

