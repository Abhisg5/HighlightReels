//
//  CacheService.swift
//  HighlightReels
//
//  Created by Abhi Gaddipati on 12/1/25.
//

import Foundation

/// Service for caching data locally for offline access and performance
class CacheService {
    static let shared = CacheService()
    
    private let cacheDirectory: URL
    private let userDefaults = UserDefaults.standard
    
    private init() {
        let cacheDir = FileManager.default.urls(for: .cachesDirectory, in: .userDomainMask).first!
        cacheDirectory = cacheDir.appendingPathComponent("HighlightReels")
        
        // Create cache directory if it doesn't exist
        try? FileManager.default.createDirectory(at: cacheDirectory, withIntermediateDirectories: true)
    }
    
    // MARK: - User Cache
    
    func cacheUser(_ user: User) {
        if let encoded = try? JSONEncoder().encode(user) {
            userDefaults.set(encoded, forKey: "cached_user_\(user.id)")
        }
    }
    
    func getCachedUser(userId: String) -> User? {
        guard let data = userDefaults.data(forKey: "cached_user_\(userId)"),
              let user = try? JSONDecoder().decode(User.self, from: data) else {
            return nil
        }
        return user
    }
    
    // MARK: - Reel Cache
    
    func cacheReel(_ reel: ReelPost) {
        if let encoded = try? JSONEncoder().encode(reel) {
            userDefaults.set(encoded, forKey: "cached_reel_\(reel.id)")
        }
    }
    
    func getCachedReel(reelId: String) -> ReelPost? {
        guard let data = userDefaults.data(forKey: "cached_reel_\(reelId)"),
              let reel = try? JSONDecoder().decode(ReelPost.self, from: data) else {
            return nil
        }
        return reel
    }
    
    // MARK: - Video Cache
    
    func cacheVideo(url: URL, reelId: String) -> URL? {
        let cachedURL = cacheDirectory.appendingPathComponent("\(reelId).mov")
        
        do {
            if FileManager.default.fileExists(atPath: cachedURL.path) {
                return cachedURL
            }
            
            try FileManager.default.copyItem(at: url, to: cachedURL)
            return cachedURL
        } catch {
            print("❌ Failed to cache video: \(error)")
            return nil
        }
    }
    
    func getCachedVideoURL(reelId: String) -> URL? {
        let cachedURL = cacheDirectory.appendingPathComponent("\(reelId).mov")
        return FileManager.default.fileExists(atPath: cachedURL.path) ? cachedURL : nil
    }
    
    // MARK: - Clear Cache
    
    func clearCache() {
        try? FileManager.default.removeItem(at: cacheDirectory)
        try? FileManager.default.createDirectory(at: cacheDirectory, withIntermediateDirectories: true)
        
        // Clear UserDefaults cache
        let keys = userDefaults.dictionaryRepresentation().keys
        for key in keys where key.hasPrefix("cached_") {
            userDefaults.removeObject(forKey: key)
        }
    }
}

