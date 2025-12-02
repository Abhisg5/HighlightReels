//
//  WeeklyNarrative.swift
//  HighlightReels
//
//  Created by Abhi Gaddipati on 12/1/25.
//

import Foundation

/// AI-generated narrative and captions for the highlight reel
struct WeeklyNarrative: Codable {
    let intro: String // Opening line for the reel
    let summaryLines: [String] // Per-theme or per-cluster narrative lines
    let perClipCaptions: [String: String] // Map from MediaItem.id.uuidString to caption text
    let outro: String // Closing line
    let suggestedMusicVibe: String // e.g., "upbeat pop", "lofi chill", "cinematic"
    
    init(
        intro: String,
        summaryLines: [String] = [],
        perClipCaptions: [String: String] = [:],
        outro: String,
        suggestedMusicVibe: String = "upbeat pop"
    ) {
        self.intro = intro
        self.summaryLines = summaryLines
        self.perClipCaptions = perClipCaptions
        self.outro = outro
        self.suggestedMusicVibe = suggestedMusicVibe
    }
}

