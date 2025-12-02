//
//  AutomaticReelService.swift
//  HighlightReels
//
//  Created by Abhi Gaddipati on 12/1/25.
//

import Foundation
import UserNotifications
import Combine

/// Service that handles automatic reel generation on Fridays at noon
@MainActor
class AutomaticReelService: NSObject, ObservableObject {
    @Published var pendingReelURL: URL?
    @Published var pendingNarrative: WeeklyNarrative?
    
    private let authService: AuthServiceProtocol
    private let permissionsService: PermissionsService
    private let photoLibraryService: PhotoLibraryService
    private let healthDataService: HealthDataService
    private let calendarService: CalendarService
    private let highlightScoringService: HighlightReelsScoringService
    private let aiStoryService: AIStoryService
    private let videoCompositionService: VideoCompositionService
    
    init(
        authService: AuthServiceProtocol,
        permissionsService: PermissionsService,
        photoLibraryService: PhotoLibraryService,
        healthDataService: HealthDataService,
        calendarService: CalendarService,
        highlightScoringService: HighlightReelsScoringService,
        aiStoryService: AIStoryService,
        videoCompositionService: VideoCompositionService
    ) {
        self.authService = authService
        self.permissionsService = permissionsService
        self.photoLibraryService = photoLibraryService
        self.healthDataService = healthDataService
        self.calendarService = calendarService
        self.highlightScoringService = highlightScoringService
        self.aiStoryService = aiStoryService
        self.videoCompositionService = videoCompositionService ?? VideoCompositionService(photoLibraryService: photoLibraryService)
        
        super.init()
        setupNotificationObserver()
    }
    
    private func setupNotificationObserver() {
        UNUserNotificationCenter.current().delegate = self
    }
    
    /// Generates a reel automatically (called on Friday at noon)
    func generateWeeklyReel() async {
        guard let user = try? await authService.getCurrentUser() else {
            print("⚠️ No user logged in, skipping automatic reel generation")
            return
        }
        
        // Check if we should generate (Friday at noon)
        guard ReelSchedulerService.shared.shouldGenerateReel(for: user) else {
            return
        }
        
        print("🎬 Starting automatic reel generation...")
        
        // Create a temporary HomeViewModel to generate the reel
        let homeViewModel = HomeViewModel(
            permissionsService: permissionsService,
            photoLibraryService: photoLibraryService,
            healthDataService: healthDataService,
            calendarService: calendarService,
            highlightScoringService: highlightScoringService,
            aiStoryService: aiStoryService,
            videoCompositionService: videoCompositionService
        )
        
        await homeViewModel.generateReel()
        
        if case .completed = homeViewModel.generationState,
           let reelURL = homeViewModel.currentReelURL,
           let narrative = homeViewModel.currentNarrative {
            
            pendingReelURL = reelURL
            pendingNarrative = narrative
            
            // Update user's last generated timestamp
            let updatedUser = User(
                id: user.id,
                phoneNumber: user.phoneNumber,
                displayName: user.displayName,
                birthday: user.birthday,
                createdAt: user.createdAt,
                lastReelGeneratedAt: Date()
            )
            // TODO: Save to backend
            // try? await backendService.updateUser(updatedUser)
            
            // Send push notification
            PushNotificationService.shared.sendReelReadyNotification()
            
            print("✅ Automatic reel generated successfully!")
        }
    }
}

extension AutomaticReelService: UNUserNotificationCenterDelegate {
    func userNotificationCenter(
        _ center: UNUserNotificationCenter,
        didReceive response: UNNotificationResponse,
        withCompletionHandler completionHandler: @escaping () -> Void
    ) {
        if response.notification.request.identifier == "weekly-reel-generation" {
            Task {
                await generateWeeklyReel()
            }
        }
        completionHandler()
    }
    
    func userNotificationCenter(
        _ center: UNUserNotificationCenter,
        willPresent notification: UNNotification,
        withCompletionHandler completionHandler: @escaping (UNNotificationPresentationOptions) -> Void
    ) {
        // Show notification even when app is in foreground
        completionHandler([.banner, .sound, .badge])
    }
}

