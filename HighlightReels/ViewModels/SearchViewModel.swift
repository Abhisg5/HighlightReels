//
//  SearchViewModel.swift
//  HighlightReels
//
//  Created by Abhi Gaddipati on 12/1/25.
//

import Foundation
import Combine

@MainActor
class SearchViewModel: ObservableObject {
    @Published var searchResults: [User] = []
    @Published var isLoading = false
    @Published var errorMessage: String?
    
    private let backendService: BackendServiceProtocol
    private let currentUserId: String
    
    init(backendService: BackendServiceProtocol = MockBackendService.shared, currentUserId: String) {
        self.backendService = backendService
        self.currentUserId = currentUserId
    }
    
    func searchUsers(query: String) async {
        guard !query.isEmpty else {
            searchResults = []
            return
        }
        
        isLoading = true
        errorMessage = nil
        
        do {
            var results = try await backendService.searchUsers(query: query)
            // Filter out current user
            results = results.filter { $0.id != currentUserId }
            searchResults = results
        } catch {
            errorMessage = "Search failed: \(error.localizedDescription)"
            searchResults = []
        }
        
        isLoading = false
    }
    
    func followUser(_ user: User) async {
        do {
            try await backendService.followUser(userId: currentUserId, targetUserId: user.id)
        } catch {
            errorMessage = "Failed to follow user: \(error.localizedDescription)"
        }
    }
    
    func unfollowUser(_ user: User) async {
        do {
            try await backendService.unfollowUser(userId: currentUserId, targetUserId: user.id)
        } catch {
            errorMessage = "Failed to unfollow user: \(error.localizedDescription)"
        }
    }
}

