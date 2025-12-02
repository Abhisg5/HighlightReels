//
//  PermissionsService.swift
//  HighlightReels
//
//  Created by Abhi Gaddipati on 12/1/25.
//

import Foundation
import Combine
import Photos
import HealthKit
import EventKit

/// Manages app permissions for Photos, Health, and Calendar
@MainActor
class PermissionsService: ObservableObject {
    @Published var photosStatus: PHAuthorizationStatus = .notDetermined
    @Published var healthStatus: HKAuthorizationStatus = .notDetermined
    @Published var calendarStatus: EKAuthorizationStatus = .notDetermined
    
    // Use a persistent event store instance for Calendar
    private let eventStore = EKEventStore()
    
    var allGranted: Bool {
        (photosStatus == .authorized || photosStatus == .limited) &&
        healthStatus == .sharingAuthorized &&
        calendarStatus == .authorized
    }
    
    var hasAnyPermission: Bool {
        (photosStatus == .authorized || photosStatus == .limited) ||
        healthStatus == .sharingAuthorized ||
        calendarStatus == .authorized
    }
    
    init() {
        checkAllPermissionsSync()
        // Also do async check in background to verify Health access
        Task { @MainActor in
            await checkAllPermissionsAsync()
        }
    }
    
    func checkAllPermissions() {
        checkAllPermissionsSync()
        // Also do async check to verify Health access
        Task { @MainActor in
            await checkAllPermissionsAsync()
        }
    }
    
    private func checkAllPermissionsAsync() async {
        photosStatus = PHPhotoLibrary.authorizationStatus(for: .readWrite)
        
        // Check HealthKit status - handle missing entitlement gracefully
        let healthStore = HKHealthStore()
        let stepType = HKQuantityType.quantityType(forIdentifier: .stepCount)!
        
        do {
            var status = healthStore.authorizationStatus(for: stepType)
            let initialStatusString = status == .sharingAuthorized ? "AUTHORIZED ✅" : 
                                     status == .sharingDenied ? "DENIED ❌" : "NOT DETERMINED"
            print("🔍 Health permission check (initial): \(status.rawValue) - \(initialStatusString)")
            
            // If status shows denied, verify by actually trying to read data
            // Sometimes authorizationStatus doesn't reflect the actual permissions
            if status == .sharingDenied {
                print("⚠️ Health shows denied - verifying by attempting to read data...")
                
                // Try a quick test query to see if we actually have access
                // Note: This might fail if there's no data, so we check the error type
                let canRead = await withCheckedContinuation { continuation in
                    let testPredicate = HKQuery.predicateForSamples(
                        withStart: Date().addingTimeInterval(-86400), // Last 24 hours
                        end: Date(),
                        options: .strictStartDate
                    )
                    
                    let query = HKStatisticsQuery(
                        quantityType: stepType,
                        quantitySamplePredicate: testPredicate,
                        options: .cumulativeSum
                    ) { _, result, error in
                        if let error = error as NSError? {
                            // Check if error is due to authorization or just no data
                            // Error code 4 = authorization error
                            // Other errors might just mean no data available
                            if error.domain == "com.apple.healthkit" && error.code == 4 {
                                print("❌ Health: Authorization error - cannot read data")
                                continuation.resume(returning: false)
                            } else {
                                // Other error (like no data) - we still have permission
                                print("⚠️ Health: Query error but not authorization error: \(error.localizedDescription)")
                                print("✅ Health: Treating as authorized (error might be due to no data)")
                                continuation.resume(returning: true)
                            }
                        } else {
                            // No error means we can read
                            print("✅ Health: Can read data - treating as authorized")
                            continuation.resume(returning: true)
                        }
                    }
                    healthStore.execute(query)
                }
                
                if canRead {
                    print("✅ Health: Verified access - treating as authorized despite status")
                    status = .sharingAuthorized
                } else {
                    print("❌ Health: Cannot read data - status denied is correct")
                }
            }
            
            healthStatus = status
            let finalStatusString = status == .sharingAuthorized ? "AUTHORIZED ✅" : 
                                   status == .sharingDenied ? "DENIED ❌" : "NOT DETERMINED"
            print("🔍 Health permission check (final): \(status.rawValue) - \(finalStatusString)")
        } catch {
            // HealthKit entitlement not configured - set to notDetermined
            print("❌ Error checking Health status: \(error)")
            healthStatus = .notDetermined
        }
        
        // authorizationStatus is a static method, not instance method
        let calendarCheck = EKEventStore.authorizationStatus(for: .event)
        
        // Only update if the new status is more permissive or if current status is notDetermined
        // This prevents authorized status from being overwritten by a temporary notDetermined
        if calendarCheck == .authorized {
            calendarStatus = .authorized
        } else if calendarStatus == .notDetermined {
            calendarStatus = calendarCheck
        } else if calendarCheck == .denied && calendarStatus != .authorized {
            calendarStatus = .denied
        }
        // If calendarStatus is already authorized, keep it even if check shows something else
        
        let calendarStatusName = calendarStatus == .authorized ? "AUTHORIZED ✅" : 
                                 calendarStatus == .denied ? "DENIED ❌" : 
                                 calendarStatus == .restricted ? "RESTRICTED" : "NOT DETERMINED"
        print("🔍 Calendar permission check: system=\(calendarCheck.rawValue), stored=\(calendarStatus.rawValue) - \(calendarStatusName)")
        
        // If we think it's authorized but check shows notDetermined, there's a mismatch
        if calendarStatus == .authorized && calendarCheck == .notDetermined {
            print("⚠️ Calendar: Status mismatch - keeping authorized status (system may need time to update)")
        }
    }
    
    // Synchronous wrapper for backwards compatibility
    func checkAllPermissionsSync() {
        photosStatus = PHPhotoLibrary.authorizationStatus(for: .readWrite)
        
        // Check HealthKit status - handle missing entitlement gracefully
        let healthStore = HKHealthStore()
        let stepType = HKQuantityType.quantityType(forIdentifier: .stepCount)!
        
        do {
            let status = healthStore.authorizationStatus(for: stepType)
            healthStatus = status
            let statusString = status == .sharingAuthorized ? "AUTHORIZED ✅" : 
                              status == .sharingDenied ? "DENIED ❌" : "NOT DETERMINED"
            print("🔍 Health permission check: \(status.rawValue) - \(statusString)")
        } catch {
            print("❌ Error checking Health status: \(error)")
            healthStatus = .notDetermined
        }
        
        let calendarCheck = EKEventStore.authorizationStatus(for: .event)
        
        // Only update if the new status is more permissive or if current status is notDetermined
        // This prevents authorized status from being overwritten by a temporary notDetermined
        if calendarCheck == .authorized {
            calendarStatus = .authorized
        } else if calendarStatus == .notDetermined {
            calendarStatus = calendarCheck
        } else if calendarCheck == .denied && calendarStatus != .authorized {
            calendarStatus = .denied
        }
        // If calendarStatus is already authorized, keep it even if check shows something else
        
        let calendarStatusName = calendarStatus == .authorized ? "AUTHORIZED ✅" : 
                                 calendarStatus == .denied ? "DENIED ❌" : 
                                 calendarStatus == .restricted ? "RESTRICTED" : "NOT DETERMINED"
        print("🔍 Calendar permission check: system=\(calendarCheck.rawValue), stored=\(calendarStatus.rawValue) - \(calendarStatusName)")
    }
    
    func requestPhotosPermission() async -> PHAuthorizationStatus {
        let status = await PHPhotoLibrary.requestAuthorization(for: .readWrite)
        await MainActor.run {
            photosStatus = status
            print("📸 Photos permission status updated: \(status)")
            if status == .authorized || status == .limited {
                print("✅ Photos permission GRANTED")
            }
        }
        return status
    }
    
    func requestHealthPermission() async -> Bool {
        guard HKHealthStore.isHealthDataAvailable() else {
            print("⚠️ HealthKit not available on this device")
            await MainActor.run {
                healthStatus = .notDetermined
            }
            return false
        }
        
        let healthStore = HKHealthStore()
        let stepType = HKQuantityType.quantityType(forIdentifier: .stepCount)!
        let workoutType = HKObjectType.workoutType()
        
        // Check current status before requesting
        let initialStatus: HKAuthorizationStatus
        do {
            initialStatus = healthStore.authorizationStatus(for: stepType)
            print("🏥 Current Health permission status before request: \(initialStatus.rawValue)")
            
            // If status shows denied but user says it's enabled in Settings,
            // try to verify by actually attempting to read data
            if initialStatus == .sharingDenied {
                print("⚠️ Health status shows denied, but verifying by attempting to read data...")
                
                // Try to execute a simple query to see if we actually have access
                // This is a more reliable check than just authorizationStatus
                let testPredicate = HKQuery.predicateForSamples(
                    withStart: Date().addingTimeInterval(-86400), // Last 24 hours
                    end: Date(),
                    options: .strictStartDate
                )
                
                // Try a quick test query - if this works, we have access regardless of status
                let canRead = await withCheckedContinuation { continuation in
                    let query = HKStatisticsQuery(
                        quantityType: stepType,
                        quantitySamplePredicate: testPredicate,
                        options: .cumulativeSum
                    ) { _, result, error in
                        if error == nil {
                            // No error means we can read (even if result is nil)
                            continuation.resume(returning: true)
                        } else {
                            // Error means we can't read
                            continuation.resume(returning: false)
                        }
                    }
                    healthStore.execute(query)
                }
                
                if canRead {
                    print("✅ Health: Can actually read data despite status showing denied - treating as authorized")
                    await MainActor.run {
                        healthStatus = .sharingAuthorized
                    }
                    return true
                } else {
                    print("❌ Health: Cannot read data - status denied is correct")
                }
            }
        } catch {
            print("❌ Error checking initial Health status: \(error)")
            await MainActor.run {
                healthStatus = .notDetermined
            }
            return false
        }
        
        // If already denied and we couldn't read data, user needs to go to Settings
        if initialStatus == .sharingDenied {
            print("⚠️ Health permission was previously denied. User must enable it in Settings > Privacy & Security > Health > Highlights")
            await MainActor.run {
                healthStatus = .sharingDenied
            }
            return false
        }
        
        do {
            print("🏥 Requesting Health permission...")
            try await healthStore.requestAuthorization(toShare: [], read: [stepType, workoutType])
            
            // Wait a bit longer for the system to update the status
            try? await Task.sleep(nanoseconds: 300_000_000) // 0.3 seconds
            
            // Re-check status after request
            let status: HKAuthorizationStatus
            do {
                status = healthStore.authorizationStatus(for: stepType)
            } catch {
                print("❌ Error checking Health status after request: \(error)")
                await MainActor.run {
                    healthStatus = .notDetermined
                }
                return false
            }
            
            await MainActor.run {
                healthStatus = status
                let statusString: String
                switch status {
                case .notDetermined:
                    statusString = "notDetermined (0) - Permission dialog may not have appeared"
                case .sharingDenied:
                    statusString = "sharingDenied (1) - User denied or needs to enable in Settings"
                case .sharingAuthorized:
                    statusString = "sharingAuthorized (2)"
                @unknown default:
                    statusString = "unknown"
                }
                print("🏥 Health permission status after request: \(status.rawValue) - \(statusString)")
                if status == .sharingAuthorized {
                    print("✅ Health permission GRANTED")
                } else if status == .sharingDenied {
                    print("❌ Health permission DENIED")
                    print("💡 If you clicked 'Allow', try:")
                    print("   1. Delete and reinstall the app (to reset permissions)")
                    print("   2. Or go to Settings > Privacy & Security > Health > Highlights and enable it manually")
                } else {
                    print("❌ Health permission still notDetermined")
                    print("💡 The permission dialog may not have appeared. Try:")
                    print("   1. Make sure HealthKit capability is enabled in Xcode")
                    print("   2. Clean build folder and rebuild")
                    print("   3. Delete app and reinstall")
                }
            }
            return status == .sharingAuthorized
        } catch {
            print("❌ HealthKit request error: \(error.localizedDescription)")
            print("💡 Error details: \(error)")
            
            // Check if it's an entitlement error
            if let nsError = error as NSError?,
               nsError.domain == "com.apple.healthkit",
               nsError.code == 4 {
                print("❌ HealthKit entitlement missing! Make sure:")
                print("   1. HealthKit capability is added in Xcode")
                print("   2. App is rebuilt after adding capability")
                print("   3. App is signed with proper provisioning profile")
            }
            
            await MainActor.run {
                // Try to get the current status even after error
                do {
                    let errorStatus = healthStore.authorizationStatus(for: stepType)
                    healthStatus = errorStatus
                    print("🏥 Health status after error: \(errorStatus.rawValue)")
                } catch {
                    healthStatus = .notDetermined
                }
            }
            return false
        }
    }
    
    func requestCalendarPermission() async -> EKAuthorizationStatus {
        print("📅 Requesting Calendar permission...")
        
        // Check current status before requesting
        let initialStatus = EKEventStore.authorizationStatus(for: .event)
        print("📅 Calendar initial status before request: \(initialStatus.rawValue)")
        
        // If already authorized, return immediately
        if initialStatus == .authorized {
            print("✅ Calendar permission already authorized")
            await MainActor.run {
                calendarStatus = .authorized
            }
            return .authorized
        }
        
        var authStatus: EKAuthorizationStatus = .notDetermined
        var granted = false
        
        do {
            // Use the instance for requestAccess
            granted = try await eventStore.requestAccess(to: .event)
            print("📅 Calendar permission request result: \(granted)")
            
            // Wait longer for system to update the status
            // The system can take a moment to propagate the authorization status
            for attempt in 1...5 {
                try? await Task.sleep(nanoseconds: 200_000_000) // 0.2 seconds per attempt
                authStatus = EKEventStore.authorizationStatus(for: .event)
                print("📅 Calendar status check attempt \(attempt): \(authStatus.rawValue)")
                
                if authStatus == .authorized {
                    print("✅ Calendar status confirmed as authorized")
                    break
                } else if authStatus == .denied {
                    print("❌ Calendar status confirmed as denied")
                    break
                }
            }
            
            // If requestAccess returned true but status is still notDetermined after waiting,
            // trust the boolean result (the system may not update immediately)
            if granted && authStatus == .notDetermined {
                print("⚠️ Calendar: Request returned true but status still notDetermined after waiting, trusting granted result")
                authStatus = .authorized
            } else if !granted {
                // If requestAccess returned false, user denied
                authStatus = .denied
            }
        } catch {
            print("❌ Calendar request error: \(error.localizedDescription)")
            authStatus = EKEventStore.authorizationStatus(for: .event)
        }
        
        await MainActor.run {
            calendarStatus = authStatus
            let statusName = authStatus == .authorized ? "authorized" : 
                           authStatus == .denied ? "denied" : 
                           authStatus == .notDetermined ? "notDetermined" : "restricted"
            print("📅 Calendar permission status updated: \(authStatus.rawValue) (\(statusName))")
            if authStatus == .authorized {
                print("✅ Calendar permission GRANTED")
            } else {
                print("❌ Calendar permission NOT granted (status: \(authStatus.rawValue) - \(statusName))")
            }
        }
        return authStatus
    }
}

