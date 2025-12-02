//
//  SettingsView.swift
//  HighlightReels
//
//  Created by Abhi Gaddipati on 12/1/25.
//

import SwiftUI
import Photos
import HealthKit
import EventKit
import UIKit

struct SettingsView: View {
    @ObservedObject var authViewModel: AuthViewModel
    @ObservedObject var permissionsService: PermissionsService
    
    var body: some View {
        NavigationStack {
            List {
                // Profile Section
                Section("Profile") {
                    HStack {
                        Text("Phone Number")
                        Spacer()
                        Text(authViewModel.currentUser?.phoneNumber ?? "")
                            .foregroundStyle(.secondary)
                    }
                    
                    NavigationLink("Change Phone Number") {
                        // TODO: Implement phone number change
                        Text("Phone number change coming soon")
                    }
                }
                
                // Permissions Section
                Section("Permissions") {
                    PermissionToggleRow(
                        title: "Photos",
                        description: "Access your photos to create highlights",
                        isEnabled: permissionsService.photosStatus == .authorized || permissionsService.photosStatus == .limited,
                        action: {
                            Task {
                                if permissionsService.photosStatus == .authorized || permissionsService.photosStatus == .limited {
                                    // Open Settings app
                                    if let settingsUrl = URL(string: UIApplication.openSettingsURLString) {
                                        await UIApplication.shared.open(settingsUrl)
                                    }
                                } else {
                                    _ = await permissionsService.requestPhotosPermission()
                                    permissionsService.checkAllPermissions()
                                }
                            }
                        }
                    )
                    
                    PermissionToggleRow(
                        title: "Health",
                        description: "Include steps and workouts in your highlights",
                        isEnabled: permissionsService.healthStatus == .sharingAuthorized,
                        action: {
                            Task {
                                if permissionsService.healthStatus == .sharingAuthorized {
                                    // Open Settings app
                                    if let settingsUrl = URL(string: UIApplication.openSettingsURLString) {
                                        await UIApplication.shared.open(settingsUrl)
                                    }
                                } else {
                                    _ = await permissionsService.requestHealthPermission()
                                    permissionsService.checkAllPermissions()
                                }
                            }
                        }
                    )
                    
                    PermissionToggleRow(
                        title: "Calendar",
                        description: "Mention events in your highlights",
                        isEnabled: permissionsService.calendarStatus == .authorized,
                        action: {
                            Task {
                                if permissionsService.calendarStatus == .authorized {
                                    // Open Settings app
                                    if let settingsUrl = URL(string: UIApplication.openSettingsURLString) {
                                        await UIApplication.shared.open(settingsUrl)
                                    }
                                } else {
                                    _ = await permissionsService.requestCalendarPermission()
                                    permissionsService.checkAllPermissions()
                                }
                            }
                        }
                    )
                }
                
                // Account Section
                Section("Account") {
                    Button(role: .destructive, action: {
                        Task {
                            await authViewModel.signOut()
                        }
                    }) {
                        Text("Sign Out")
                    }
                }
            }
            .navigationTitle("Settings")
        }
    }
}

struct PermissionToggleRow: View {
    let title: String
    let description: String
    let isEnabled: Bool
    let action: () -> Void
    
    var body: some View {
        HStack {
            VStack(alignment: .leading, spacing: 4) {
                Text(title)
                    .font(.body)
                Text(description)
                    .font(.caption)
                    .foregroundStyle(.secondary)
            }
            
            Spacer()
            
            Toggle("", isOn: .constant(isEnabled))
                .disabled(true)
                .onTapGesture {
                    action()
                }
        }
        .contentShape(Rectangle())
        .onTapGesture {
            action()
        }
    }
}

