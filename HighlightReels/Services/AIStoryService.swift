//
//  AIStoryService.swift
//  HighlightReels
//
//  Created by Abhi Gaddipati on 12/1/25.
//

import Foundation

/// Protocol for AI story generation services
protocol AIStoryService {
    func generateNarrative(
        for summary: WeeklySummary,
        config: ReelConfig,
        highlights: [MediaItem]
    ) async throws -> WeeklyNarrative
}

/// Mock implementation that returns deterministic, fun narratives
class MockAIStoryService: AIStoryService {
    func generateNarrative(
        for summary: WeeklySummary,
        config: ReelConfig,
        highlights: [MediaItem]
    ) async throws -> WeeklyNarrative {
        // Simulate network delay
        try await Task.sleep(nanoseconds: 500_000_000) // 0.5 seconds
        
        let intro = generateIntro(for: summary, vibe: config.vibe)
        let summaryLines = generateSummaryLines(for: summary, highlights: highlights)
        let perClipCaptions = generateCaptions(for: highlights, vibe: config.vibe)
        let outro = generateOutro(for: summary, vibe: config.vibe)
        let musicVibe = suggestMusicVibe(for: config.vibe)
        
        return WeeklyNarrative(
            intro: intro,
            summaryLines: summaryLines,
            perClipCaptions: perClipCaptions,
            outro: outro,
            suggestedMusicVibe: musicVibe
        )
    }
    
    private func generateIntro(for summary: WeeklySummary, vibe: ReelConfig.Vibe) -> String {
        switch vibe {
        case .playful:
            return "Here's what went down this week! 🎉"
        case .cinematic:
            return "A week in the life..."
        case .motivational:
            return "This week, you made it happen."
        }
    }
    
    private func generateSummaryLines(for summary: WeeklySummary, highlights: [MediaItem]) -> [String] {
        var lines: [String] = []
        
        if summary.workoutCount > 0 {
            lines.append("\(summary.workoutCount) workout\(summary.workoutCount > 1 ? "s" : "") crushed 💪")
        }
        
        if let avgSteps = summary.avgSteps, avgSteps > 0 {
            let stepsK = Int(avgSteps / 1000)
            lines.append("\(stepsK)k steps on average")
        }
        
        if !summary.headlineEvents.isEmpty {
            let event = summary.headlineEvents.first!
            lines.append("\(event.title) ✨")
        }
        
        // Add theme-based lines
        for (theme, count) in summary.highlightsByTheme.prefix(3) {
            let themeName = theme.capitalized
            lines.append("\(count) \(themeName) moment\(count > 1 ? "s" : "")")
        }
        
        return lines
    }
    
    private func generateCaptions(for highlights: [MediaItem], vibe: ReelConfig.Vibe) -> [String: String] {
        var captions: [String: String] = [:]
        
        let captionTemplates: [ReelConfig.Vibe: [String]] = [
            .playful: [
                "Living my best life ✨",
                "Good vibes only 🌟",
                "Making memories 📸",
                "This was the moment",
                "Pure joy right here",
                "Can't stop, won't stop",
                "Living for this"
            ],
            .cinematic: [
                "A moment captured",
                "Time stands still",
                "In this frame",
                "The story continues",
                "Life in motion",
                "A chapter unfolds"
            ],
            .motivational: [
                "Every step counts",
                "Progress, not perfection",
                "You did that",
                "Keep going",
                "Small wins matter",
                "Building the life you want"
            ]
        ]
        
        let templates = captionTemplates[vibe] ?? captionTemplates[.playful]!
        
        for highlight in highlights {
            let caption = templates.randomElement() ?? "A moment to remember"
            captions[highlight.id.uuidString] = caption
        }
        
        return captions
    }
    
    private func generateOutro(for summary: WeeklySummary, vibe: ReelConfig.Vibe) -> String {
        switch vibe {
        case .playful:
            return "Until next week! 🚀"
        case .cinematic:
            return "The story continues..."
        case .motivational:
            return "Here's to another week of growth."
        }
    }
    
    private func suggestMusicVibe(for vibe: ReelConfig.Vibe) -> String {
        switch vibe {
        case .playful:
            return "upbeat pop"
        case .cinematic:
            return "cinematic ambient"
        case .motivational:
            return "energetic electronic"
        }
    }
}

/// HTTP-based AI story service (stub implementation)
class HTTPAIStoryService: AIStoryService {
    private let apiKey: String
    private let baseURL: String
    
    init(apiKey: String, baseURL: String = "https://api.openai.com/v1/chat/completions") {
        self.apiKey = apiKey
        self.baseURL = baseURL
    }
    
    func generateNarrative(
        for summary: WeeklySummary,
        config: ReelConfig,
        highlights: [MediaItem]
    ) async throws -> WeeklyNarrative {
        // TODO: Implement actual HTTP request to AI service
        // For now, fall back to mock
        let mockService = MockAIStoryService()
        return try await mockService.generateNarrative(for: summary, config: config, highlights: highlights)
        
        /*
         Example implementation structure:
         
         let systemPrompt = buildSystemPrompt(vibe: config.vibe)
         let userPrompt = buildUserPrompt(summary: summary, highlights: highlights)
         
         let requestBody: [String: Any] = [
             "model": "gpt-4",
             "messages": [
                 ["role": "system", "content": systemPrompt],
                 ["role": "user", "content": userPrompt]
             ],
             "temperature": 0.7
         ]
         
         // Make HTTP request...
         // Parse response...
         // Return WeeklyNarrative
         */
    }
    
    private func buildSystemPrompt(vibe: ReelConfig.Vibe) -> String {
        let vibeDescription: String
        switch vibe {
        case .playful:
            vibeDescription = "playful, energetic, and fun"
        case .cinematic:
            vibeDescription = "cinematic, artistic, and visually focused"
        case .motivational:
            vibeDescription = "motivational, inspiring, and uplifting"
        }
        
        return """
        You are a creative storyteller that generates short, engaging narratives for highlight reels.
        Your tone should be \(vibeDescription).
        Generate:
        1. A short intro (1 sentence)
        2. 3-5 summary lines (one sentence each)
        3. Short captions for each clip (1-5 words each)
        4. A short outro (1 sentence)
        5. A music vibe suggestion (e.g., "upbeat pop", "lofi chill")
        
        Keep everything concise and engaging for a 20-40 second video.
        """
    }
    
    private func buildUserPrompt(summary: WeeklySummary, highlights: [MediaItem]) -> String {
        // Convert summary and highlights to JSON-like prompt
        // This would be structured for the AI to understand
        return """
        Create a narrative for this week:
        - \(summary.photoCount) photos, \(summary.videoCount) videos
        - Average steps: \(summary.avgSteps ?? 0)
        - Workouts: \(summary.workoutCount)
        - Events: \(summary.headlineEvents.map { $0.title }.joined(separator: ", "))
        - Themes: \(summary.highlightsByTheme.map { "\($0.key): \($0.value)" }.joined(separator: ", "))
        """
    }
}

