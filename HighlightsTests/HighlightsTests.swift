//
//  HighlightReelsTests.swift
//  HighlightReelsTests
//
//  Created by Abhi Gaddipati on 12/1/25.
//

import Testing
import Foundation
@testable import Highlights

struct HighlightsTests {
    
    // MARK: - HighlightReelsScoringService Tests
    
    @Test func testHighlightScoringSelectsTopItems() {
        let service = HighlightReelsScoringService()
        
        // Create test media items with varying scores
        let items = (0..<50).map { index in
            MediaItem(
                assetIdentifier: "test_\(index)",
                type: index % 3 == 0 ? .video : .photo,
                creationDate: Date().addingTimeInterval(-Double(index * 3600)),
                isFavorite: index % 5 == 0,
                score: Double(index) // Higher index = higher score
            )
        }
        
        let selected = service.selectHighlights(from: items, maxCount: 15)
        
        #expect(selected.count <= 15)
        #expect(selected.count > 0)
    }
    
    @Test func testHighlightScoringPrefersFavorites() {
        let service = HighlightReelsScoringService()
        
        let favoriteItem = MediaItem(
            assetIdentifier: "favorite",
            type: .photo,
            creationDate: Date(),
            isFavorite: true
        )
        
        let regularItem = MediaItem(
            assetIdentifier: "regular",
            type: .photo,
            creationDate: Date(),
            isFavorite: false
        )
        
        let selected = service.selectHighlights(from: [regularItem, favoriteItem], maxCount: 1)
        
        #expect(selected.count == 1)
        #expect(selected.first?.isFavorite == true)
    }
    
    @Test func testHighlightScoringPrefersWeekendContent() {
        let service = HighlightReelsScoringService()
        
        let calendar = Calendar.current
        let weekday = calendar.date(bySettingHour: 12, minute: 0, second: 0, of: Date())!
        let weekend = calendar.date(byAdding: .day, value: 6 - calendar.component(.weekday, from: weekday), to: weekday)!
        
        let weekdayItem = MediaItem(
            assetIdentifier: "weekday",
            type: .photo,
            creationDate: weekday,
            isFavorite: false
        )
        
        let weekendItem = MediaItem(
            assetIdentifier: "weekend",
            type: .photo,
            creationDate: weekend,
            isFavorite: false
        )
        
        let selected = service.selectHighlights(from: [weekdayItem, weekendItem], maxCount: 1)
        
        #expect(selected.count == 1)
        #expect(selected.first?.creationDate.isWeekend == true)
    }
    
    // MARK: - AIStoryService Tests
    
    @Test func testMockAIStoryServiceGeneratesNarrative() async throws {
        let service = MockAIStoryService()
        
        let summary = WeeklySummary(
            dateRange: WeeklySummary.DateRange(
                start: Date().addingTimeInterval(-7 * 24 * 3600),
                end: Date()
            ),
            photoCount: 25,
            videoCount: 5,
            workoutCount: 3,
            workoutTypes: ["Running", "Yoga"],
            highlightsByTheme: ["gym": 5, "food": 3]
        )
        
        let config = ReelConfig(duration: .medium, vibe: .playful)
        let highlights = [
            MediaItem(assetIdentifier: "test1", type: .photo, creationDate: Date()),
            MediaItem(assetIdentifier: "test2", type: .video, creationDate: Date())
        ]
        
        let narrative = try await service.generateNarrative(
            for: summary,
            config: config,
            highlights: highlights
        )
        
        #expect(!narrative.intro.isEmpty)
        #expect(!narrative.outro.isEmpty)
        #expect(narrative.perClipCaptions.count == highlights.count)
        #expect(!narrative.suggestedMusicVibe.isEmpty)
    }
    
    @Test func testMockAIStoryServiceVibeAffectsTone() async throws {
        let service = MockAIStoryService()
        
        let summary = WeeklySummary(
            dateRange: WeeklySummary.DateRange(start: Date(), end: Date()),
            photoCount: 10
        )
        
        let playfulConfig = ReelConfig(vibe: .playful)
        let cinematicConfig = ReelConfig(vibe: .cinematic)
        let motivationalConfig = ReelConfig(vibe: .motivational)
        
        let highlights = [MediaItem(assetIdentifier: "test", type: .photo, creationDate: Date())]
        
        let playfulNarrative = try await service.generateNarrative(
            for: summary,
            config: playfulConfig,
            highlights: highlights
        )
        
        let cinematicNarrative = try await service.generateNarrative(
            for: summary,
            config: cinematicConfig,
            highlights: highlights
        )
        
        let motivationalNarrative = try await service.generateNarrative(
            for: summary,
            config: motivationalConfig,
            highlights: highlights
        )
        
        // Different vibes should produce different intros
        #expect(playfulNarrative.intro != cinematicNarrative.intro)
        #expect(cinematicNarrative.intro != motivationalNarrative.intro)
        #expect(playfulNarrative.intro != motivationalNarrative.intro)
    }
    
    // MARK: - WeeklySummary Tests
    
    @Test func testWeeklySummaryCalculatesTotalMediaCount() {
        let summary = WeeklySummary(
            dateRange: WeeklySummary.DateRange(start: Date(), end: Date()),
            photoCount: 10,
            videoCount: 5,
            screenshotCount: 3
        )
        
        #expect(summary.totalMediaCount == 18)
    }
    
    @Test func testWeeklySummaryHandlesEmptyData() {
        let summary = WeeklySummary(
            dateRange: WeeklySummary.DateRange(start: Date(), end: Date())
        )
        
        #expect(summary.photoCount == 0)
        #expect(summary.videoCount == 0)
        #expect(summary.totalMediaCount == 0)
        #expect(summary.workoutCount == 0)
        #expect(summary.headlineEvents.isEmpty)
    }
    
    // MARK: - ReelConfig Tests
    
    @Test func testReelConfigDurationTimeInterval() {
        #expect(ReelConfig.Duration.short.timeInterval == 15.0)
        #expect(ReelConfig.Duration.medium.timeInterval == 30.0)
        #expect(ReelConfig.Duration.long.timeInterval == 45.0)
    }
    
    @Test func testReelConfigLast7Days() {
        let dateRange = ReelConfig.DateRange.last7Days()
        let daysDifference = Calendar.current.dateComponents(
            [.day],
            from: dateRange.start,
            to: dateRange.end
        ).day ?? 0
        
        #expect(daysDifference == 7)
    }
    
    // MARK: - DateRangeUtils Tests
    
    @Test func testDateIsWeekend() {
        let calendar = Calendar.current
        let today = Date()
        let weekday = calendar.component(.weekday, from: today)
        
        // Find next Saturday
        let daysUntilSaturday = (7 - weekday + 1) % 7
        let saturday = calendar.date(byAdding: .day, value: daysUntilSaturday, to: today)!
        
        #expect(saturday.isWeekend == true)
    }
}
