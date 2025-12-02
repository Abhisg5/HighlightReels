//
//  HomeViewModel.swift
//  HighlightReels
//
//  Created by Abhi Gaddipati on 12/1/25.
//

import Foundation
import SwiftUI
import Combine

@MainActor
class HomeViewModel: ObservableObject {
    // Dependencies
    private let permissionsService: PermissionsService
    private let photoLibraryService: PhotoLibraryService
    private let healthDataService: HealthDataService
    private let calendarService: CalendarService
    private let highlightScoringService: HighlightReelsScoringService
    private let aiStoryService: AIStoryService
    private let videoCompositionService: VideoCompositionService
    
    // Published state
    @Published var permissionsState: PermissionsState = .checking
    @Published var generationState: GenerationState = .idle
    @Published var currentReelURL: URL?
    @Published var currentNarrative: WeeklyNarrative?
    @Published var errorMessage: String?
    
    // Configuration
    @Published var selectedDuration: ReelConfig.Duration = .medium
    @Published var selectedVibe: ReelConfig.Vibe = .playful
    
    enum PermissionsState {
        case checking
        case allGranted
        case partial
        case missing
    }
    
    enum GenerationState {
        case idle
        case collecting
        case selecting
        case generatingStory
        case composing
        case completed
        case failed(String)
    }
    
    init(
        permissionsService: PermissionsService,
        photoLibraryService: PhotoLibraryService,
        healthDataService: HealthDataService,
        calendarService: CalendarService,
        highlightScoringService: HighlightReelsScoringService,
        aiStoryService: AIStoryService,
        videoCompositionService: VideoCompositionService
    ) {
        self.permissionsService = permissionsService
        self.photoLibraryService = photoLibraryService
        self.healthDataService = healthDataService
        self.calendarService = calendarService
        self.highlightScoringService = highlightScoringService
        self.aiStoryService = aiStoryService
        self.videoCompositionService = videoCompositionService
        
        updatePermissionsState()
    }
    
    func updatePermissionsState() {
        permissionsService.checkAllPermissions()
        
        if permissionsService.allGranted {
            permissionsState = .allGranted
        } else if permissionsService.hasAnyPermission {
            permissionsState = .partial
        } else {
            permissionsState = .missing
        }
    }
    
    func requestAllPermissions() async {
        _ = await permissionsService.requestPhotosPermission()
        _ = await permissionsService.requestHealthPermission()
        _ = await permissionsService.requestCalendarPermission()
        updatePermissionsState()
    }
    
    func generateReel() async {
        guard permissionsState != .missing else {
            errorMessage = "Please grant permissions first"
            return
        }
        
        generationState = .collecting
        errorMessage = nil
        
        let config = ReelConfig(
            duration: selectedDuration,
            vibe: selectedVibe,
            dateRange: .last7Days()
        )
        
        do {
            // Step 1: Collect media
            generationState = .collecting
            let dateRange = DateInterval(
                start: config.dateRange.start,
                end: config.dateRange.end
            )
            let mediaItems = try await photoLibraryService.fetchMediaItems(in: dateRange)
            
            guard !mediaItems.isEmpty else {
                generationState = .failed("No media found in the last 7 days")
                errorMessage = "No photos or videos found"
                return
            }
            
            // Step 2: Collect health and calendar data
            let avgSteps = try? await healthDataService.fetchAverageSteps(in: dateRange)
            let workoutResult = try? await healthDataService.fetchWorkouts(in: dateRange)
            let (workoutCount, workoutTypes) = workoutResult ?? (0, [])
            let headlineEvents = try? await calendarService.fetchHeadlineEvents(in: dateRange) ?? []
            
            // Step 3: Select highlights
            generationState = .selecting
            let maxHighlights = min(30, max(15, Int(config.duration.timeInterval / 2))) // ~2 seconds per clip
            let highlights = highlightScoringService.selectHighlights(
                from: mediaItems,
                maxCount: maxHighlights
            )
            
            // Step 4: Build summary
            let highlightsByTheme = Dictionary(grouping: highlights, by: { $0.clusterTag ?? "other" })
                .mapValues { $0.count }
            
            let summary = WeeklySummary(
                dateRange: WeeklySummary.DateRange(
                    start: config.dateRange.start,
                    end: config.dateRange.end
                ),
                photoCount: mediaItems.filter { $0.type == .photo || $0.type == .screenshot }.count,
                videoCount: mediaItems.filter { $0.type == .video }.count,
                screenshotCount: mediaItems.filter { $0.type == .screenshot }.count,
                avgSteps: avgSteps,
                workoutCount: workoutCount ?? 0,
                workoutTypes: workoutTypes ?? [],
                headlineEvents: headlineEvents ?? [],
                highlightsByTheme: highlightsByTheme
            )
            
            // Step 5: Generate narrative
            generationState = .generatingStory
            let narrative = try await aiStoryService.generateNarrative(
                for: summary,
                config: config,
                highlights: highlights
            )
            currentNarrative = narrative
            
            // Step 6: Compose video
            generationState = .composing
            let reelURL = try await videoCompositionService.createReel(
                from: highlights,
                narrative: narrative,
                config: config
            )
            
            currentReelURL = reelURL
            generationState = .completed
            
        } catch {
            let errorMsg = error.localizedDescription
            generationState = .failed(errorMsg)
            errorMessage = errorMsg
        }
    }
    
    var canGenerate: Bool {
        if case .missing = permissionsState {
            return false
        }
        if case .idle = generationState {
            return true
        }
        return false
    }
    
    var statusMessage: String {
        switch generationState {
        case .idle:
            return "Ready to create your highlight reel"
        case .collecting:
            return "Collecting your week..."
        case .selecting:
            return "Picking highlights..."
        case .generatingStory:
            return "Writing your story..."
        case .composing:
            return "Composing your reel..."
        case .completed:
            return "Your reel is ready!"
        case .failed(let message):
            return "Error: \(message)"
        }
    }
}

