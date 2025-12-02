//
//  ProfileViewModel.swift
//  HighlightReels
//
//  Created by Abhi Gaddipati on 12/1/25.
//

import Foundation
import Combine

@MainActor
class ProfileViewModel: ObservableObject {
    @Published var user: User?
    @Published var reels: [ReelPost] = []
    @Published var isLoading = false
    @Published var errorMessage: String?
    @Published var isFollowing = false
    @Published var followerCount = 0
    @Published var followingCount = 0
    
    private let backendService: BackendServiceProtocol
    private let currentUserId: String
    let profileUserId: String // The user whose profile we're viewing
    
    init(
        backendService: BackendServiceProtocol = MockBackendService.shared,
        currentUserId: String,
        profileUserId: String
    ) {
        self.backendService = backendService
        self.currentUserId = currentUserId
        self.profileUserId = profileUserId
    }
    
    func loadProfile() async {
        isLoading = true
        errorMessage = nil
        
        do {
            user = try await backendService.getUser(userId: profileUserId)
            reels = try await backendService.getReels(userId: profileUserId)
            
            // Load follow status if viewing someone else's profile
            if profileUserId != currentUserId {
                let following = try await backendService.getFollowing(userId: currentUserId)
                isFollowing = following.contains { $0.id == profileUserId }
            }
            
            // Load follower/following counts
            let followers = try await backendService.getFollowers(userId: profileUserId)
            let following = try await backendService.getFollowing(userId: profileUserId)
            followerCount = followers.count
            followingCount = following.count
        } catch {
            errorMessage = "Failed to load profile: \(error.localizedDescription)"
        }
        
        isLoading = false
    }
    
    func toggleFollow() async {
        guard let user = user else { return }
        
        if isFollowing {
            await unfollowUser(user)
        } else {
            await followUser(user)
        }
    }
    
    private func followUser(_ user: User) async {
        do {
            try await backendService.followUser(userId: currentUserId, targetUserId: user.id)
            isFollowing = true
            followerCount += 1
        } catch {
            errorMessage = "Failed to follow: \(error.localizedDescription)"
        }
    }
    
    private func unfollowUser(_ user: User) async {
        do {
            try await backendService.unfollowUser(userId: currentUserId, targetUserId: user.id)
            isFollowing = false
            followerCount = max(0, followerCount - 1)
        } catch {
            errorMessage = "Failed to unfollow: \(error.localizedDescription)"
        }
    }
}

