//
//  HomeView.swift
//  HighlightReels
//
//  Created by Abhi Gaddipati on 12/1/25.
//

import SwiftUI

struct HomeView: View {
    @ObservedObject var viewModel: HomeViewModel
    @State private var showPreview = false
    
    var body: some View {
        NavigationStack {
            ZStack {
                // Background gradient
                LinearGradient(
                    colors: [Color.purple.opacity(0.3), Color.blue.opacity(0.3)],
                    startPoint: .topLeading,
                    endPoint: .bottomTrailing
                )
                .ignoresSafeArea()
                
                ScrollView {
                    VStack(spacing: 24) {
                        // Header
                        VStack(spacing: 8) {
                            Image(systemName: "sparkles.tv")
                                .font(.system(size: 60))
                                .foregroundStyle(.purple)
                            
                            Text("HighlightReels")
                                .font(.largeTitle)
                                .fontWeight(.bold)
                            
                            Text("Turn your week into a 30-second story")
                                .font(.subheadline)
                                .foregroundStyle(.secondary)
                        }
                        .padding(.top, 40)
                        
                        // Configuration section
                        VStack(alignment: .leading, spacing: 16) {
                            Text("Settings")
                                .font(.headline)
                                .padding(.horizontal)
                            
                            // Duration picker
                            VStack(alignment: .leading, spacing: 8) {
                                Text("Duration")
                                    .font(.subheadline)
                                    .foregroundStyle(.secondary)
                                
                                Picker("Duration", selection: $viewModel.selectedDuration) {
                                    ForEach(ReelConfig.Duration.allCases) { duration in
                                        Text(duration.displayName).tag(duration)
                                    }
                                }
                                .pickerStyle(.segmented)
                            }
                            .padding(.horizontal)
                            
                            // Vibe picker
                            VStack(alignment: .leading, spacing: 8) {
                                Text("Vibe")
                                    .font(.subheadline)
                                    .foregroundStyle(.secondary)
                                
                                Picker("Vibe", selection: $viewModel.selectedVibe) {
                                    ForEach(ReelConfig.Vibe.allCases) { vibe in
                                        Text(vibe.displayName).tag(vibe)
                                    }
                                }
                                .pickerStyle(.segmented)
                            }
                            .padding(.horizontal)
                        }
                        .padding(.vertical)
                        .background(Color(.systemBackground).opacity(0.8))
                        .cornerRadius(16)
                        .padding(.horizontal)
                        
                        // Generate button
                        Button(action: {
                            Task {
                                await viewModel.generateReel()
                                if case .completed = viewModel.generationState {
                                    showPreview = true
                                }
                            }
                        }) {
                            HStack {
                                if case .idle = viewModel.generationState {
                                    Image(systemName: "sparkles")
                                } else {
                                    ProgressView()
                                        .progressViewStyle(.circular)
                                        .scaleEffect(0.8)
                                }
                                
                                Text(viewModel.statusMessage)
                                    .fontWeight(.semibold)
                            }
                            .frame(maxWidth: .infinity)
                            .padding()
                            .background(
                                viewModel.canGenerate
                                    ? LinearGradient(
                                        colors: [.purple, .blue],
                                        startPoint: .leading,
                                        endPoint: .trailing
                                    )
                                    : LinearGradient(
                                        colors: [.gray, .gray],
                                        startPoint: .leading,
                                        endPoint: .trailing
                                    )
                            )
                            .foregroundStyle(.white)
                            .cornerRadius(16)
                        }
                        .disabled(!viewModel.canGenerate)
                        .padding(.horizontal)
                        
                        // Status message
                        if case .failed = viewModel.generationState, let error = viewModel.errorMessage {
                            Text(error)
                                .font(.caption)
                                .foregroundStyle(.red)
                                .padding(.horizontal)
                        }
                    }
                    .padding(.bottom, 40)
                }
            }
            .navigationDestination(isPresented: $showPreview) {
                if let reelURL = viewModel.currentReelURL {
                    ReelPreviewView(
                        reelURL: reelURL,
                        narrative: viewModel.currentNarrative
                    )
                }
            }
        }
    }
}

#Preview {
    let permissionsService = PermissionsService()
    let photoService = PhotoLibraryService()
    let healthService = HealthDataService()
    let calendarService = CalendarService()
    let scoringService = HighlightReelsScoringService()
    let aiService = MockAIStoryService()
    let videoService = VideoCompositionService(photoLibraryService: photoService)
    
    let viewModel = HomeViewModel(
        permissionsService: permissionsService,
        photoLibraryService: photoService,
        healthDataService: healthService,
        calendarService: calendarService,
        highlightScoringService: scoringService,
        aiStoryService: aiService,
        videoCompositionService: videoService
    )
    
    return HomeView(viewModel: viewModel)
}

