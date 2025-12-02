//
//  HighlightReelsApp.swift
//  HighlightReels
//
//  Created by Abhi Gaddipati on 12/1/25.
//

import SwiftUI
import UserNotifications
import FirebaseCore

@main
struct HighlightReelsApp: App {
    @StateObject private var authViewModel: AuthViewModel
    @StateObject private var permissionsService = PermissionsService()
    @StateObject private var automaticReelService: AutomaticReelService
    
    @UIApplicationDelegateAdaptor(AppDelegate.self) var appDelegate
    
    init() {
        // Initialize Firebase
        FirebaseApp.configure()
        
        // Initialize services with production implementations
        // Use Messaging Service if configured (supports Sender IDs), otherwise use phone number
        let smsService: TwilioSMSService
        if let messagingServiceSID = Config.twilioMessagingServiceSID {
            smsService = TwilioSMSService(
                accountSID: Config.twilioAccountSID,
                authToken: Config.twilioAuthToken,
                messagingServiceSID: messagingServiceSID
            )
        } else {
            smsService = TwilioSMSService(
                accountSID: Config.twilioAccountSID,
                authToken: Config.twilioAuthToken,
                fromNumber: Config.twilioFromNumber
            )
        }
        let backendService = FirebaseBackendService()
        let authService = ProductionAuthService(
            smsService: smsService,
            backendService: backendService
        )
        let permissionsService = PermissionsService()
        let photoService = PhotoLibraryService()
        let healthService = HealthDataService()
        let calendarService = CalendarService()
        let scoringService = HighlightReelsScoringService()
        let aiService = MockAIStoryService() // TODO: Replace with real AI service
        let videoService = VideoCompositionService(photoLibraryService: photoService)
        
        _authViewModel = StateObject(wrappedValue: AuthViewModel(authService: authService))
        
        _automaticReelService = StateObject(wrappedValue: AutomaticReelService(
            authService: authService,
            permissionsService: permissionsService,
            photoLibraryService: photoService,
            healthDataService: healthService,
            calendarService: calendarService,
            highlightScoringService: scoringService,
            aiStoryService: aiService,
            videoCompositionService: videoService
        ))
        
        // Schedule automatic reel generation
        ReelSchedulerService.shared.scheduleWeeklyReelGeneration()
        
        // Register for push notifications
        PushNotificationService.shared.registerForPushNotifications()
    }
    
    var body: some Scene {
        WindowGroup {
            RootView()
                .environmentObject(authViewModel)
                .environmentObject(permissionsService)
                .environmentObject(automaticReelService)
                .onAppear {
                    // Set notification delegate
                    UNUserNotificationCenter.current().delegate = automaticReelService
                }
        }
    }
}

// App delegate for handling push notifications
class AppDelegate: NSObject, UIApplicationDelegate {
    func application(
        _ application: UIApplication,
        didRegisterForRemoteNotificationsWithDeviceToken deviceToken: Data
    ) {
        PushNotificationService.shared.didRegisterForRemoteNotifications(deviceToken: deviceToken)
    }
    
    func application(
        _ application: UIApplication,
        didFailToRegisterForRemoteNotificationsWithError error: Error
    ) {
        print("❌ Failed to register for remote notifications: \(error)")
    }
}
