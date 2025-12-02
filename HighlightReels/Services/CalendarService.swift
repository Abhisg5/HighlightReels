//
//  CalendarService.swift
//  HighlightReels
//
//  Created by Abhi Gaddipati on 12/1/25.
//

import Foundation
import EventKit

/// Service for fetching calendar events from EventKit
class CalendarService {
    private let eventStore = EKEventStore()
    
    /// Fetches notable events from the specified date range
    func fetchHeadlineEvents(in dateRange: DateInterval, maxCount: Int = 5) async throws -> [WeeklySummary.CalendarEvent] {
        let status = EKEventStore.authorizationStatus(for: .event)
        
        guard status == .authorized else {
            return [] // Permission not granted, return empty gracefully
        }
        
        let predicate = eventStore.predicateForEvents(
            withStart: dateRange.start,
            end: dateRange.end,
            calendars: nil
        )
        
        let events = eventStore.events(matching: predicate)
        
        // Filter for notable events (non-all-day, or those with locations, or with specific keywords)
        let notableEvents = events
            .filter { event in
                // Prefer events with locations or specific titles
                !event.isAllDay || event.location != nil || event.title.contains(where: { $0.isLetter })
            }
            .prefix(maxCount)
            .map { event in
                WeeklySummary.CalendarEvent(
                    title: event.title,
                    date: event.startDate,
                    location: event.location
                )
            }
        
        return Array(notableEvents)
    }
}

