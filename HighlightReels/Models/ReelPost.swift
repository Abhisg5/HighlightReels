//
//  ReelPost.swift
//  HighlightReels
//
//  Created by Abhi Gaddipati on 12/1/25.
//

import Foundation

/// A posted highlight reel
struct ReelPost: Identifiable, Codable {
    let id: String
    let userId: String
    let reelURL: URL
    let narrative: WeeklyNarrative
    let config: ReelConfig
    let createdAt: Date
    var isPublished: Bool
    var caption: String?
    var editedReelURL: URL? // If user edited before posting
    
    init(
        id: String = UUID().uuidString,
        userId: String,
        reelURL: URL,
        narrative: WeeklyNarrative,
        config: ReelConfig,
        createdAt: Date = Date(),
        isPublished: Bool = false,
        caption: String? = nil,
        editedReelURL: URL? = nil
    ) {
        self.id = id
        self.userId = userId
        self.reelURL = reelURL
        self.narrative = narrative
        self.config = config
        self.createdAt = createdAt
        self.isPublished = isPublished
        self.caption = caption
        self.editedReelURL = editedReelURL
    }
}

