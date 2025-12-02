//
//  BackendService.swift
//  HighlightReels
//
//  Created by Abhi Gaddipati on 12/1/25.
//

import Foundation
import FirebaseFirestore
import FirebaseStorage
import FirebaseAuth

/// Protocol for backend services (can be implemented with Firebase, AWS, custom API, etc.)
protocol BackendServiceProtocol {
    // User management
    func createUser(_ user: User) async throws
    func updateUser(_ user: User) async throws
    func getUser(userId: String) async throws -> User?
    func searchUsers(query: String) async throws -> [User]
    
    // Friends/Following
    func followUser(userId: String, targetUserId: String) async throws
    func unfollowUser(userId: String, targetUserId: String) async throws
    func getFollowing(userId: String) async throws -> [User]
    func getFollowers(userId: String) async throws -> [User]
    
    // Reels
    func uploadReel(_ reel: ReelPost, videoURL: URL) async throws -> String
    func getReels(userId: String) async throws -> [ReelPost]
    func getFeedReels(userId: String) async throws -> [ReelPost]
    func deleteReel(reelId: String) async throws
    
    // Notifications
    func registerDeviceToken(_ token: String, userId: String) async throws
}

/// Production-ready implementation using Firebase
@MainActor
class FirebaseBackendService: BackendServiceProtocol {
    private let db = Firestore.firestore()
    private let storage = Storage.storage()
    
    init() {
        // Firebase is initialized via GoogleService-Info.plist
    }
    
    // MARK: - User Management
    
    func createUser(_ user: User) async throws {
        let userData: [String: Any] = [
            "id": user.id,
            "phoneNumber": user.phoneNumber,
            "displayName": user.displayName,
            "birthday": user.birthday?.timeIntervalSince1970 ?? 0,
            "createdAt": user.createdAt.timeIntervalSince1970,
            "lastReelGeneratedAt": user.lastReelGeneratedAt?.timeIntervalSince1970 ?? 0
        ]
        
        try await db.collection("users").document(user.id).setData(userData)
    }
    
    func updateUser(_ user: User) async throws {
        let userData: [String: Any] = [
            "id": user.id,
            "phoneNumber": user.phoneNumber,
            "displayName": user.displayName,
            "birthday": user.birthday?.timeIntervalSince1970 ?? 0,
            "createdAt": user.createdAt.timeIntervalSince1970,
            "lastReelGeneratedAt": user.lastReelGeneratedAt?.timeIntervalSince1970 ?? 0
        ]
        
        try await db.collection("users").document(user.id).updateData(userData)
    }
    
    func getUser(userId: String) async throws -> User? {
        let document = try await db.collection("users").document(userId).getDocument()
        
        guard document.exists, let data = document.data() else {
            return nil
        }
        
        return try decodeUser(from: data)
    }
    
    func searchUsers(query: String) async throws -> [User] {
        let lowerQuery = query.lowercased()
        
        // Search by display name
        let nameQuery = try await db.collection("users")
            .whereField("displayName", isGreaterThanOrEqualTo: lowerQuery)
            .whereField("displayName", isLessThanOrEqualTo: lowerQuery + "\u{f8ff}")
            .limit(to: 20)
            .getDocuments()
        
        // Search by phone number
        let phoneQuery = try await db.collection("users")
            .whereField("phoneNumber", isEqualTo: query)
            .limit(to: 20)
            .getDocuments()
        
        var users: [User] = []
        var seenIds = Set<String>()
        
        for document in nameQuery.documents + phoneQuery.documents {
            if let user = try? decodeUser(from: document.data()),
               !seenIds.contains(user.id) {
                users.append(user)
                seenIds.insert(user.id)
            }
        }
        
        return users
    }
    
    // MARK: - Friends/Following
    
    func followUser(userId: String, targetUserId: String) async throws {
        try await db.collection("follows").document("\(userId)_\(targetUserId)").setData([
            "followerId": userId,
            "followingId": targetUserId,
            "createdAt": Date().timeIntervalSince1970
        ])
    }
    
    func unfollowUser(userId: String, targetUserId: String) async throws {
        try await db.collection("follows").document("\(userId)_\(targetUserId)").delete()
    }
    
    func getFollowing(userId: String) async throws -> [User] {
        let query = try await db.collection("follows")
            .whereField("followerId", isEqualTo: userId)
            .getDocuments()
        
        var users: [User] = []
        for document in query.documents {
            if let followingId = document.data()["followingId"] as? String,
               let user = try? await getUser(userId: followingId) {
                users.append(user)
            }
        }
        return users
    }
    
    func getFollowers(userId: String) async throws -> [User] {
        let query = try await db.collection("follows")
            .whereField("followingId", isEqualTo: userId)
            .getDocuments()
        
        var users: [User] = []
        for document in query.documents {
            if let followerId = document.data()["followerId"] as? String,
               let user = try? await getUser(userId: followerId) {
                users.append(user)
            }
        }
        return users
    }
    
    // MARK: - Reels
    
    func uploadReel(_ reel: ReelPost, videoURL: URL) async throws -> String {
        // Upload video to Firebase Storage
        let videoRef = storage.reference().child("reels/\(reel.id).mov")
        
        let metadata = StorageMetadata()
        metadata.contentType = "video/quicktime"
        
        // Upload file using continuation for async/await compatibility
        _ = try await withCheckedThrowingContinuation { (continuation: CheckedContinuation<StorageMetadata, Error>) in
            videoRef.putFile(from: videoURL, metadata: metadata) { metadata, error in
                if let error = error {
                    continuation.resume(throwing: error)
                } else if let metadata = metadata {
                    continuation.resume(returning: metadata)
                } else {
                    continuation.resume(throwing: NSError(domain: "FirebaseStorage", code: -1, userInfo: [NSLocalizedDescriptionKey: "Unknown error"]))
                }
            }
        }
        
        let downloadURL = try await withCheckedThrowingContinuation { (continuation: CheckedContinuation<URL, Error>) in
            videoRef.downloadURL { url, error in
                if let error = error {
                    continuation.resume(throwing: error)
                } else if let url = url {
                    continuation.resume(returning: url)
                } else {
                    continuation.resume(throwing: NSError(domain: "FirebaseStorage", code: -1, userInfo: [NSLocalizedDescriptionKey: "Failed to get download URL"]))
                }
            }
        }
        
        // Save reel metadata to Firestore
        let reelData: [String: Any] = [
            "id": reel.id,
            "userId": reel.userId,
            "reelURL": downloadURL.absoluteString,
            "narrative": [
                "intro": reel.narrative.intro,
                "summaryLines": reel.narrative.summaryLines,
                "perClipCaptions": reel.narrative.perClipCaptions,
                "outro": reel.narrative.outro,
                "suggestedMusicVibe": reel.narrative.suggestedMusicVibe
            ],
            "config": [
                "duration": reel.config.duration.rawValue,
                "vibe": reel.config.vibe.rawValue,
                "dateRange": [
                    "start": reel.config.dateRange.start.timeIntervalSince1970,
                    "end": reel.config.dateRange.end.timeIntervalSince1970
                ]
            ],
            "createdAt": reel.createdAt.timeIntervalSince1970,
            "isPublished": reel.isPublished,
            "caption": reel.caption ?? "",
            "editedReelURL": reel.editedReelURL?.absoluteString ?? ""
        ]
        
        try await db.collection("reels").document(reel.id).setData(reelData)
        
        return reel.id
    }
    
    func getReels(userId: String) async throws -> [ReelPost] {
        let query = try await db.collection("reels")
            .whereField("userId", isEqualTo: userId)
            .whereField("isPublished", isEqualTo: true)
            .order(by: "createdAt", descending: true)
            .getDocuments()
        
        var reels: [ReelPost] = []
        for document in query.documents {
            if let reel = try? decodeReel(from: document.data(), id: document.documentID) {
                reels.append(reel)
            }
        }
        return reels
    }
    
    func getFeedReels(userId: String) async throws -> [ReelPost] {
        // Get users this user is following
        let following = try await getFollowing(userId: userId)
        let followingIds = following.map { $0.id }
        
        guard !followingIds.isEmpty else { return [] }
        
        // Get reels from followed users
        let query = try await db.collection("reels")
            .whereField("userId", in: followingIds)
            .whereField("isPublished", isEqualTo: true)
            .order(by: "createdAt", descending: true)
            .limit(to: 50)
            .getDocuments()
        
        var reels: [ReelPost] = []
        for document in query.documents {
            if let reel = try? decodeReel(from: document.data(), id: document.documentID) {
                reels.append(reel)
            }
        }
        return reels
    }
    
    func deleteReel(reelId: String) async throws {
        // Delete from Firestore
        try await db.collection("reels").document(reelId).delete()
        
        // Delete from Storage
        let videoRef = storage.reference().child("reels/\(reelId).mov")
        try? await videoRef.delete()
    }
    
    // MARK: - Notifications
    
    func registerDeviceToken(_ token: String, userId: String) async throws {
        try await db.collection("deviceTokens").document(userId).setData([
            "token": token,
            "updatedAt": Date().timeIntervalSince1970
        ])
    }
    
    // MARK: - Helper Methods
    
    private func decodeUser(from data: [String: Any]) throws -> User {
        guard let id = data["id"] as? String,
              let phoneNumber = data["phoneNumber"] as? String,
              let displayName = data["displayName"] as? String else {
            throw NSError(domain: "FirebaseBackendService", code: -1, userInfo: [NSLocalizedDescriptionKey: "Invalid user data"])
        }
        
        let birthday = (data["birthday"] as? TimeInterval).map { Date(timeIntervalSince1970: $0) }
        let createdAt = Date(timeIntervalSince1970: data["createdAt"] as? TimeInterval ?? Date().timeIntervalSince1970)
        let lastReelGeneratedAt = (data["lastReelGeneratedAt"] as? TimeInterval).map { Date(timeIntervalSince1970: $0) }
        
        return User(
            id: id,
            phoneNumber: phoneNumber,
            displayName: displayName,
            birthday: birthday,
            createdAt: createdAt,
            lastReelGeneratedAt: lastReelGeneratedAt
        )
    }
    
    private func decodeReel(from data: [String: Any], id: String) throws -> ReelPost? {
        guard let userId = data["userId"] as? String,
              let reelURLString = data["reelURL"] as? String,
              let reelURL = URL(string: reelURLString),
              let narrativeData = data["narrative"] as? [String: Any],
              let configData = data["config"] as? [String: Any] else {
            return nil
        }
        
        let narrative = WeeklyNarrative(
            intro: narrativeData["intro"] as? String ?? "",
            summaryLines: narrativeData["summaryLines"] as? [String] ?? [],
            perClipCaptions: narrativeData["perClipCaptions"] as? [String: String] ?? [:],
            outro: narrativeData["outro"] as? String ?? "",
            suggestedMusicVibe: narrativeData["suggestedMusicVibe"] as? String ?? "upbeat pop"
        )
        
        // Decode config
        let durationRaw = configData["duration"] as? Int ?? 30
        let duration = ReelConfig.Duration(rawValue: durationRaw) ?? .medium
        
        let vibeRaw = configData["vibe"] as? String ?? "playful"
        let vibe = ReelConfig.Vibe(rawValue: vibeRaw) ?? .playful
        
        let dateRangeData = configData["dateRange"] as? [String: Any] ?? [:]
        let dateRangeStart = (dateRangeData["start"] as? TimeInterval).map { Date(timeIntervalSince1970: $0) } ?? Date()
        let dateRangeEnd = (dateRangeData["end"] as? TimeInterval).map { Date(timeIntervalSince1970: $0) } ?? Date()
        let dateRange = ReelConfig.DateRange(start: dateRangeStart, end: dateRangeEnd)
        
        let config = ReelConfig(
            duration: duration,
            vibe: vibe,
            dateRange: dateRange
        )
        
        let createdAt = Date(timeIntervalSince1970: data["createdAt"] as? TimeInterval ?? Date().timeIntervalSince1970)
        let isPublished = data["isPublished"] as? Bool ?? false
        let caption = data["caption"] as? String
        let editedReelURL = (data["editedReelURL"] as? String).flatMap { URL(string: $0) }
        
        return ReelPost(
            id: id,
            userId: userId,
            reelURL: reelURL,
            narrative: narrative,
            config: config,
            createdAt: createdAt,
            isPublished: isPublished,
            caption: caption,
            editedReelURL: editedReelURL
        )
    }
}

/// Mock implementation for development (can be used as fallback or for testing)
actor MockBackendService: BackendServiceProtocol {
    static let shared = MockBackendService()
    
    private var users: [String: User] = [:]
    private var reels: [String: ReelPost] = [:]
    private var following: [String: Set<String>] = [:] // userId -> Set of following user IDs
    private var deviceTokens: [String: String] = [:] // userId -> deviceToken
    
    private init() {}
    
    func createUser(_ user: User) async throws {
        try await Task.sleep(nanoseconds: 300_000_000)
        users[user.id] = user
    }
    
    func updateUser(_ user: User) async throws {
        try await Task.sleep(nanoseconds: 200_000_000)
        users[user.id] = user
    }
    
    func getUser(userId: String) async throws -> User? {
        try await Task.sleep(nanoseconds: 100_000_000)
        return users[userId]
    }
    
    func searchUsers(query: String) async throws -> [User] {
        try await Task.sleep(nanoseconds: 200_000_000)
        let lowerQuery = query.lowercased()
        return users.values.filter { user in
            user.displayName.lowercased().contains(lowerQuery) ||
            user.phoneNumber.contains(query)
        }
    }
    
    func followUser(userId: String, targetUserId: String) async throws {
        try await Task.sleep(nanoseconds: 200_000_000)
        if following[userId] == nil {
            following[userId] = []
        }
        following[userId]?.insert(targetUserId)
    }
    
    func unfollowUser(userId: String, targetUserId: String) async throws {
        try await Task.sleep(nanoseconds: 200_000_000)
        following[userId]?.remove(targetUserId)
    }
    
    func getFollowing(userId: String) async throws -> [User] {
        try await Task.sleep(nanoseconds: 200_000_000)
        guard let followingIds = following[userId] else { return [] }
        return followingIds.compactMap { users[$0] }
    }
    
    func getFollowers(userId: String) async throws -> [User] {
        try await Task.sleep(nanoseconds: 200_000_000)
        var followers: [User] = []
        for (followerId, followingSet) in following {
            if followingSet.contains(userId) {
                if let user = users[followerId] {
                    followers.append(user)
                }
            }
        }
        return followers
    }
    
    func uploadReel(_ reel: ReelPost, videoURL: URL) async throws -> String {
        try await Task.sleep(nanoseconds: 1_000_000_000) // Simulate upload time
        // In production, upload video to cloud storage and get URL
        let updatedReel = ReelPost(
            id: reel.id,
            userId: reel.userId,
            reelURL: videoURL, // In production, this would be cloud URL
            narrative: reel.narrative,
            config: reel.config,
            createdAt: reel.createdAt,
            isPublished: reel.isPublished,
            caption: reel.caption,
            editedReelURL: reel.editedReelURL
        )
        reels[reel.id] = updatedReel
        return reel.id
    }
    
    func getReels(userId: String) async throws -> [ReelPost] {
        try await Task.sleep(nanoseconds: 200_000_000)
        return reels.values.filter { $0.userId == userId && $0.isPublished }
            .sorted { $0.createdAt > $1.createdAt }
    }
    
    func getFeedReels(userId: String) async throws -> [ReelPost] {
        try await Task.sleep(nanoseconds: 300_000_000)
        guard let followingIds = following[userId] else { return [] }
        var feedReels: [ReelPost] = []
        for followingId in followingIds {
            let userReels = reels.values.filter { $0.userId == followingId && $0.isPublished }
            feedReels.append(contentsOf: userReels)
        }
        return feedReels.sorted { $0.createdAt > $1.createdAt }
    }
    
    func deleteReel(reelId: String) async throws {
        try await Task.sleep(nanoseconds: 200_000_000)
        reels.removeValue(forKey: reelId)
    }
    
    func registerDeviceToken(_ token: String, userId: String) async throws {
        try await Task.sleep(nanoseconds: 100_000_000)
        deviceTokens[userId] = token
    }
}

