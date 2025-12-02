//
//  ContentView.swift
//  HighlightReels
//
//  Created by Abhi Gaddipati on 12/1/25.
//

import SwiftUI
import HealthKit

struct ContentView: View {
    @EnvironmentObject var permissionsService: PermissionsService
    
    // Create services as stored properties (only created once)
    private let photoLibraryService = PhotoLibraryService()
    private let healthDataService = HealthDataService()
    private let calendarService = CalendarService()
    private let highlightScoringService = HighlightReelsScoringService()
    private let aiStoryService: AIStoryService = MockAIStoryService()
    
    // Video composition service
    private var videoCompositionService: VideoCompositionService {
        VideoCompositionService(photoLibraryService: photoLibraryService)
    }
    
    // Create view model - initialize it properly
    @State private var homeViewModel: HomeViewModel?
    @State private var hasChosenToContinue = false
    
    var body: some View {
        Group {
            if let viewModel = homeViewModel, hasChosenToContinue && (permissionsService.allGranted || permissionsService.hasAnyPermission) {
                HomeView(viewModel: viewModel)
            } else {
                PermissionsView(
                    permissionsService: permissionsService,
                    onContinue: {
                        hasChosenToContinue = true
                    }
                )
            }
        }
        .onAppear {
            print("🔍 Checking all permissions on ContentView appear...")
            permissionsService.checkAllPermissions()
            
            // Initialize view model with the correct permissions service
            if homeViewModel == nil {
                homeViewModel = HomeViewModel(
                    permissionsService: permissionsService,
                    photoLibraryService: photoLibraryService,
                    healthDataService: healthDataService,
                    calendarService: calendarService,
                    highlightScoringService: highlightScoringService,
                    aiStoryService: aiStoryService,
                    videoCompositionService: videoCompositionService
                )
            }
        }
        .onChange(of: permissionsService.healthStatus) { oldValue, newValue in
            let oldRaw = oldValue.rawValue
            let newRaw = newValue.rawValue
            print("🔄 Health status changed: \(oldRaw) -> \(newRaw)")
        }
    }
}

#Preview {
    ContentView()
        .environmentObject(PermissionsService())
}
