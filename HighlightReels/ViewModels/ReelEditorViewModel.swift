//
//  ReelEditorViewModel.swift
//  HighlightReels
//
//  Created by Abhi Gaddipati on 12/1/25.
//

import Foundation
import Combine
import UIKit

@MainActor
class ReelEditorViewModel: ObservableObject {
    @Published var reelURL: URL?
    @Published var narrative: WeeklyNarrative?
    @Published var caption: String = ""
    @Published var isPublishing = false
    @Published var errorMessage: String?
    @Published var publishSuccess = false
    
    private let backendService: BackendServiceProtocol
    private let userId: String
    
    init(
        backendService: BackendServiceProtocol = MockBackendService.shared,
        userId: String
    ) {
        self.backendService = backendService
        self.userId = userId
    }
    
    func publishReel() async {
        guard let reelURL = reelURL,
              let narrative = narrative else {
            errorMessage = "Missing reel data"
            return
        }
        
        isPublishing = true
        errorMessage = nil
        publishSuccess = false
        
        do {
            let config = ReelConfig() // Use default config
            let reel = ReelPost(
                userId: userId,
                reelURL: reelURL,
                narrative: narrative,
                config: config,
                isPublished: true,
                caption: caption.isEmpty ? nil : caption
            )
            
            // Upload to backend
            _ = try await backendService.uploadReel(reel, videoURL: reelURL)
            
            publishSuccess = true
            print("✅ Reel published successfully")
        } catch {
            errorMessage = "Failed to publish reel: \(error.localizedDescription)"
            print("❌ Error publishing reel: \(error)")
        }
        
        isPublishing = false
    }
    
    func shareToPlatforms() {
        guard let reelURL = reelURL else { return }
        
        // Create share sheet
        let activityVC = UIActivityViewController(activityItems: [reelURL], applicationActivities: nil)
        
        // Present share sheet
        if let windowScene = UIApplication.shared.connectedScenes.first as? UIWindowScene,
           let rootViewController = windowScene.windows.first?.rootViewController {
            rootViewController.present(activityVC, animated: true)
        }
    }
    
    func shareToInstagram() {
        // Instagram sharing requires URL scheme
        // Note: Instagram doesn't have a public API for sharing, users need to use the share sheet
        shareToPlatforms()
    }
    
    func shareToTikTok() {
        // TikTok sharing also requires URL scheme or share sheet
        shareToPlatforms()
    }
}

