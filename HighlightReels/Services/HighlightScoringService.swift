//
//  HighlightReelsScoringService.swift
//  HighlightReels
//
//  Created by Abhi Gaddipati on 12/1/25.
//

import Foundation

/// Service for scoring and selecting highlight moments from media items
class HighlightReelsScoringService {
    /// Selects the top highlights from media items and assigns cluster tags
    func selectHighlights(from items: [MediaItem], maxCount: Int) -> [MediaItem] {
        // Score all items
        var scoredItems = items.map { item in
            var updated = item
            updated.score = scoreItem(item)
            updated.clusterTag = assignClusterTag(item)
            return updated
        }
        
        // Sort by score (highest first)
        scoredItems.sort { $0.score > $1.score }
        
        // Take top items, ensuring variety in cluster tags
        let selected = selectDiverseHighlights(scoredItems, maxCount: maxCount)
        
        return selected
    }
    
    /// Scores a media item based on various heuristics
    private func scoreItem(_ item: MediaItem) -> Double {
        var score: Double = 0.0
        
        // Base score
        score += 1.0
        
        // Weekend bonus
        if item.creationDate.isWeekend {
            score += 2.0
        }
        
        // Favorite bonus
        if item.isFavorite {
            score += 3.0
        }
        
        // Live photo bonus (more dynamic)
        if item.isLivePhoto {
            score += 1.5
        }
        
        // Video bonus (more engaging)
        if item.type == .video {
            score += 2.0
            // Prefer shorter videos (under 10 seconds)
            if let duration = item.duration, duration < 10.0 {
                score += 1.0
            }
        }
        
        // Screenshot penalty (usually less interesting)
        if item.type == .screenshot {
            score -= 1.0
        }
        
        // Recency bonus (more recent = slightly higher score)
        let daysAgo = Calendar.current.dateComponents([.day], from: item.creationDate, to: Date()).day ?? 7
        score += max(0.0, Double(7 - daysAgo) * 0.1)
        
        // Burst handling: if it's a burst, we might want to pick the best one
        // For now, we'll keep bursts but they don't get extra points
        // TODO: Use face detection or image quality metrics to pick best burst frame
        
        return max(0, score) // Ensure non-negative
    }
    
    /// Assigns a cluster tag to a media item based on simple heuristics
    private func assignClusterTag(_ item: MediaItem) -> String {
        let dayAndTime = item.creationDate.dayAndTimeOfDay.lowercased()
        
        // Simple heuristic-based clustering
        // TODO: Replace with AI/vision-based classification
        
        // Time-based clustering
        if dayAndTime.contains("friday night") || dayAndTime.contains("saturday night") {
            return "night out"
        } else if dayAndTime.contains("morning") && item.type == .photo {
            return "morning"
        } else if dayAndTime.contains("afternoon") {
            return "afternoon"
        }
        
        // Random assignment from common themes (for now)
        // In production, this would use ML classification
        let themes = ["gym", "food", "friends", "travel", "chill", "work", "adventure"]
        return themes.randomElement() ?? "moment"
    }
    
    /// Selects diverse highlights ensuring variety across cluster tags
    private func selectDiverseHighlights(_ scoredItems: [MediaItem], maxCount: Int) -> [MediaItem] {
        var selected: [MediaItem] = []
        var clusterCounts: [String: Int] = [:]
        
        for item in scoredItems {
            if selected.count >= maxCount {
                break
            }
            
            let cluster = item.clusterTag ?? "other"
            let currentCount = clusterCounts[cluster] ?? 0
            
            // Allow up to 3 items per cluster, or if we haven't filled quota yet
            if currentCount < 3 || selected.count < maxCount / 2 {
                selected.append(item)
                clusterCounts[cluster] = currentCount + 1
            }
        }
        
        // If we haven't filled the quota, add more items regardless of cluster
        if selected.count < maxCount {
            for item in scoredItems {
                if selected.count >= maxCount {
                    break
                }
                if !selected.contains(where: { $0.id == item.id }) {
                    selected.append(item)
                }
            }
        }
        
        return selected
    }
}

