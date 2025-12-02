//
//  MediaItem.swift
//  HighlightReels
//
//  Created by Abhi Gaddipati on 12/1/25.
//

import Foundation
import Photos

/// Represents a photo or video item from the user's library
struct MediaItem: Identifiable, Hashable {
    let id: UUID
    let assetIdentifier: String
    let type: MediaType
    let creationDate: Date
    let duration: TimeInterval? // Only for videos
    let isLivePhoto: Bool
    let isBurst: Bool
    let isFavorite: Bool
    var score: Double // For highlight selection
    var clusterTag: String? // Theme/cluster identifier (e.g., "gym", "food", "friends")
    
    enum MediaType: String, Codable {
        case photo
        case video
        case screenshot
    }
    
    init(
        id: UUID = UUID(),
        assetIdentifier: String,
        type: MediaType,
        creationDate: Date,
        duration: TimeInterval? = nil,
        isLivePhoto: Bool = false,
        isBurst: Bool = false,
        isFavorite: Bool = false,
        score: Double = 0.0,
        clusterTag: String? = nil
    ) {
        self.id = id
        self.assetIdentifier = assetIdentifier
        self.type = type
        self.creationDate = creationDate
        self.duration = duration
        self.isLivePhoto = isLivePhoto
        self.isBurst = isBurst
        self.isFavorite = isFavorite
        self.score = score
        self.clusterTag = clusterTag
    }
}

