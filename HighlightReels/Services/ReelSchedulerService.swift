//
//  ReelSchedulerService.swift
//  HighlightReels
//
//  Created by Abhi Gaddipati on 12/1/25.
//

import Foundation
import UserNotifications

/// Service for scheduling automatic reel generation (every Friday at noon)
class ReelSchedulerService {
    static let shared = ReelSchedulerService()
    
    private init() {}
    
    /// Schedules automatic reel generation for every Friday at noon
    func scheduleWeeklyReelGeneration() {
        // Request notification permission
        UNUserNotificationCenter.current().requestAuthorization(options: [.alert, .sound, .badge]) { granted, error in
            if let error = error {
                print("❌ Notification permission error: \(error)")
                return
            }
            
            if granted {
                self.setupWeeklyNotification()
            }
        }
    }
    
    private func setupWeeklyNotification() {
        let center = UNUserNotificationCenter.current()
        center.removeAllPendingNotificationRequests()
        
        // Create notification content
        let content = UNMutableNotificationContent()
        content.title = "Your Weekly Highlight Reel is Ready! 🎬"
        content.body = "Check out your automatically generated highlight reel from this week"
        content.sound = .default
        content.badge = 1
        
        // Schedule for every Friday at 12:00 PM
        var dateComponents = DateComponents()
        dateComponents.weekday = 6 // Friday (1=Sunday, 6=Friday)
        dateComponents.hour = 12
        dateComponents.minute = 0
        
        let trigger = UNCalendarNotificationTrigger(dateMatching: dateComponents, repeats: true)
        let request = UNNotificationRequest(
            identifier: "weekly-reel-generation",
            content: content,
            trigger: trigger
        )
        
        center.add(request) { error in
            if let error = error {
                print("❌ Error scheduling notification: \(error)")
            } else {
                print("✅ Weekly reel generation scheduled for Fridays at noon")
            }
        }
    }
    
    /// Checks if it's time to generate a reel (Friday at noon)
    func shouldGenerateReel(for user: User) -> Bool {
        let calendar = Calendar.current
        let now = Date()
        
        // Check if it's Friday
        let weekday = calendar.component(.weekday, from: now)
        guard weekday == 6 else { return false } // 6 = Friday
        
        // Check if it's around noon (11:30 AM - 12:30 PM)
        let hour = calendar.component(.hour, from: now)
        guard hour == 12 else { return false }
        
        // Check if we haven't generated a reel today
        if let lastGenerated = user.lastReelGeneratedAt {
            let lastGeneratedDay = calendar.startOfDay(for: lastGenerated)
            let today = calendar.startOfDay(for: now)
            if lastGeneratedDay == today {
                return false // Already generated today
            }
        }
        
        return true
    }
}

