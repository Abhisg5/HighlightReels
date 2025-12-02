//
//  FeedViewModel.swift
//  HighlightReels
//
//  Created by Abhi Gaddipati on 12/1/25.
//

import Foundation
import Combine

@MainActor
class FeedViewModel: ObservableObject {
    @Published var reels: [ReelPost] = []
    @Published var isLoading = false
    @Published var errorMessage: String?
    
    private let backendService: BackendServiceProtocol
    private let currentUserId: String
    
    init(backendService: BackendServiceProtocol = MockBackendService.shared, currentUserId: String) {
        self.backendService = backendService
        self.currentUserId = currentUserId
    }
    
    func loadFeed() async {
        isLoading = true
        errorMessage = nil
        
        do {
            reels = try await backendService.getFeedReels(userId: currentUserId)
        } catch {
            errorMessage = "Failed to load feed: \(error.localizedDescription)"
        }
        
        isLoading = false
    }
    
    func refreshFeed() async {
        await loadFeed()
    }
}

