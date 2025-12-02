//
//  PushNotificationService.swift
//  HighlightReels
//
//  Created by Abhi Gaddipati on 12/1/25.
//

import Foundation
import UserNotifications
import UIKit

/// Service for managing push notifications
class PushNotificationService: NSObject {
    static let shared = PushNotificationService()
    
    private override init() {
        super.init()
    }
    
    /// Registers for push notifications
    func registerForPushNotifications() {
        UNUserNotificationCenter.current().requestAuthorization(options: [.alert, .sound, .badge]) { granted, error in
            if let error = error {
                print("❌ Push notification permission error: \(error)")
                return
            }
            
            if granted {
                DispatchQueue.main.async {
                    UIApplication.shared.registerForRemoteNotifications()
                }
            }
        }
    }
    
    /// Handles device token registration
    func didRegisterForRemoteNotifications(deviceToken: Data) {
        let tokenParts = deviceToken.map { data in String(format: "%02.2hhx", data) }
        let token = tokenParts.joined()
        print("📱 Device token: \(token)")
        
        // TODO: Send token to backend
        // backendService.registerDeviceToken(token, userId: currentUserId)
    }
    
    /// Sends a local notification when reel is ready
    func sendReelReadyNotification() {
        let content = UNMutableNotificationContent()
        content.title = "Your Weekly Highlight Reel is Ready! 🎬"
        content.body = "Check out your automatically generated highlight reel from this week"
        content.sound = .default
        content.badge = 1
        content.userInfo = ["type": "reel_ready"]
        
        let request = UNNotificationRequest(
            identifier: UUID().uuidString,
            content: content,
            trigger: nil // Send immediately
        )
        
        UNUserNotificationCenter.current().add(request) { error in
            if let error = error {
                print("❌ Error sending notification: \(error)")
            } else {
                print("✅ Reel ready notification sent")
            }
        }
    }
}

