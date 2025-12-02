//
//  PermissionsView.swift
//  HighlightReels
//
//  Created by Abhi Gaddipati on 12/1/25.
//

import SwiftUI
import Photos
import HealthKit
import EventKit

struct PermissionsView: View {
    @ObservedObject var permissionsService: PermissionsService
    let onContinue: () -> Void
    @State private var isRequesting = false
    
    var body: some View {
        VStack(spacing: 32) {
            // Header
            VStack(spacing: 16) {
                Image(systemName: "lock.shield")
                    .font(.system(size: 60))
                    .foregroundStyle(.blue)
                
                Text("We Need Your Permission")
                    .font(.title)
                    .fontWeight(.bold)
                
                Text("HighlightReels needs access to create your personalized reels")
                    .font(.subheadline)
                    .foregroundStyle(.secondary)
                    .multilineTextAlignment(.center)
                    .padding(.horizontal)
            }
            .padding(.top, 60)
            
            // Permission cards
            VStack(spacing: 16) {
                PermissionCard(
                    icon: "photo.on.rectangle",
                    title: "Photos",
                    description: "To select your best moments from the week",
                    status: permissionsService.photosStatus,
                    action: {
                        Task {
                            isRequesting = true
                            _ = await permissionsService.requestPhotosPermission()
                            // Re-check all permissions to update UI
                            permissionsService.checkAllPermissions()
                            isRequesting = false
                        }
                    }
                )
                
                PermissionCard(
                    icon: "heart.fill",
                    title: "Health",
                    description: permissionsService.healthStatus == .sharingDenied ? 
                        "Permission denied. Enable in Settings > Privacy & Security > Health" :
                        "To include your steps and workouts in the story",
                    status: permissionsService.healthStatus.asPHStatus,
                    action: {
                        Task {
                            isRequesting = true
                            let granted = await permissionsService.requestHealthPermission()
                            
                            // If denied, wait a moment then re-check (user might have gone to Settings)
                            if !granted {
                                try? await Task.sleep(nanoseconds: 500_000_000) // 0.5 seconds
                            }
                            
                            // Re-check all permissions to update UI
                            permissionsService.checkAllPermissions()
                            isRequesting = false
                        }
                    }
                )
                
                PermissionCard(
                    icon: "calendar",
                    title: "Calendar",
                    description: "To mention events like trips and meetings",
                    status: permissionsService.calendarStatus.asPHStatus,
                    action: {
                        Task {
                            isRequesting = true
                            _ = await permissionsService.requestCalendarPermission()
                            // Re-check all permissions to update UI
                            permissionsService.checkAllPermissions()
                            isRequesting = false
                        }
                    }
                )
            }
            .padding(.horizontal)
            
            Spacer()
            
            // Continue button - only show when at least one permission is granted
            if permissionsService.hasAnyPermission {
                VStack(spacing: 12) {
                    Text("You can continue with partial permissions")
                        .font(.caption)
                        .foregroundStyle(.secondary)
                    
                    Button(action: onContinue) {
                        HStack {
                            Text("Continue")
                                .fontWeight(.semibold)
                            Image(systemName: "arrow.right")
                        }
                        .frame(maxWidth: .infinity)
                        .padding()
                        .background(
                            LinearGradient(
                                colors: [.purple, .blue],
                                startPoint: .leading,
                                endPoint: .trailing
                            )
                        )
                        .foregroundStyle(.white)
                        .cornerRadius(16)
                    }
                    .padding(.horizontal)
                }
                .padding(.bottom, 20)
            } else {
                Text("Grant at least one permission to continue")
                    .font(.caption)
                    .foregroundStyle(.secondary)
                    .padding(.bottom, 20)
            }
        }
        .disabled(isRequesting)
        .onAppear {
            print("📱 PermissionsView appeared - rechecking permissions...")
            permissionsService.checkAllPermissions()
        }
    }
}

struct PermissionCard: View {
    let icon: String
    let title: String
    let description: String
    let status: PHAuthorizationStatus
    let action: () -> Void
    
    private var statusText: String {
        switch status {
        case .authorized, .limited:
            return "Granted"
        case .denied, .restricted:
            return "Denied"
        case .notDetermined:
            return "Not Set"
        @unknown default:
            return "Unknown"
        }
    }
    
    private var statusColor: Color {
        switch status {
        case .authorized, .limited:
            return .green
        case .denied, .restricted:
            return .red
        case .notDetermined:
            return .orange
        @unknown default:
            return .gray
        }
    }
    
    var body: some View {
        HStack(spacing: 16) {
            Image(systemName: icon)
                .font(.title2)
                .foregroundStyle(.blue)
                .frame(width: 40)
            
            VStack(alignment: .leading, spacing: 4) {
                Text(title)
                    .font(.headline)
                
                Text(description)
                    .font(.caption)
                    .foregroundStyle(.secondary)
            }
            
            Spacer()
            
            VStack(spacing: 4) {
                Text(statusText)
                    .font(.caption)
                    .foregroundStyle(statusColor)
                
                if status != .authorized && status != .limited {
                    Button("Grant") {
                        action()
                    }
                    .buttonStyle(.bordered)
                    .controlSize(.small)
                }
            }
        }
        .padding()
        .background(Color(.systemBackground))
        .cornerRadius(12)
        .shadow(radius: 2)
    }
}

// Extension to convert EKAuthorizationStatus to PHAuthorizationStatus for display
extension EKAuthorizationStatus {
    var asPHStatus: PHAuthorizationStatus {
        switch self {
        case .authorized:
            return .authorized
        case .denied:
            return .denied
        case .restricted:
            return .restricted
        case .notDetermined:
            return .notDetermined
        @unknown default:
            return .notDetermined
        }
    }
}

// Extension to convert HKAuthorizationStatus to PHAuthorizationStatus for display
extension HKAuthorizationStatus {
    var asPHStatus: PHAuthorizationStatus {
        switch self {
        case .sharingAuthorized:
            return .authorized
        case .notDetermined:
            return .notDetermined
        @unknown default:
            return .notDetermined
        }
    }
}

