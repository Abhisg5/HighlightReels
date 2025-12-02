//
//  ProfileView.swift
//  HighlightReels
//
//  Created by Abhi Gaddipati on 12/1/25.
//

import SwiftUI
import AVKit

struct ProfileView: View {
    @ObservedObject var authViewModel: AuthViewModel
    @EnvironmentObject var automaticReelService: AutomaticReelService
    @State private var viewModel: ProfileViewModel?
    @State private var showReelEditor = false
    
    private var pendingReelURL: URL? {
        automaticReelService.pendingReelURL
    }
    
    private var pendingNarrative: WeeklyNarrative? {
        automaticReelService.pendingNarrative
    }
    
    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(spacing: 20) {
                    // Profile header
                    VStack(spacing: 8) {
                        Image(systemName: "person.circle.fill")
                            .font(.system(size: 80))
                            .foregroundStyle(.purple)
                        
                        Text(viewModel?.user?.displayName ?? authViewModel.currentUser?.displayName ?? "User")
                            .font(.title2)
                            .fontWeight(.bold)
                        
                        Text(viewModel?.user?.phoneNumber ?? authViewModel.currentUser?.phoneNumber ?? "")
                            .font(.subheadline)
                            .foregroundStyle(.secondary)
                        
                        // Stats
                        HStack(spacing: 32) {
                            VStack {
                                Text("\(viewModel?.reels.count ?? 0)")
                                    .font(.headline)
                                Text("Reels")
                                    .font(.caption)
                                    .foregroundStyle(.secondary)
                            }
                            
                            VStack {
                                Text("\(viewModel?.followerCount ?? 0)")
                                    .font(.headline)
                                Text("Followers")
                                    .font(.caption)
                                    .foregroundStyle(.secondary)
                            }
                            
                            VStack {
                                Text("\(viewModel?.followingCount ?? 0)")
                                    .font(.headline)
                                Text("Following")
                                    .font(.caption)
                                    .foregroundStyle(.secondary)
                            }
                        }
                        .padding(.top, 8)
                    }
                    .padding()
                    
                    // New reel notification
                    if pendingReelURL != nil {
                        VStack(spacing: 12) {
                            Text("🎬 New Reel Ready!")
                                .font(.headline)
                            
                            Text("Your weekly highlight reel has been automatically generated")
                                .font(.caption)
                                .foregroundStyle(.secondary)
                                .multilineTextAlignment(.center)
                            
                            Button("Edit & Post") {
                                showReelEditor = true
                            }
                            .padding()
                            .background(
                                LinearGradient(
                                    colors: [.purple, .blue],
                                    startPoint: .leading,
                                    endPoint: .trailing
                                )
                            )
                            .foregroundStyle(.white)
                            .cornerRadius(12)
                        }
                        .padding()
                        .background(Color(.systemGray6))
                        .cornerRadius(16)
                        .padding(.horizontal)
                    }
                    
                    // Reels grid
                    if let viewModel = viewModel {
                        if viewModel.isLoading && viewModel.reels.isEmpty {
                            ProgressView()
                                .padding()
                        } else if viewModel.reels.isEmpty && pendingReelURL == nil {
                            VStack(spacing: 16) {
                                Image(systemName: "sparkles.tv")
                                    .font(.system(size: 60))
                                    .foregroundStyle(.secondary)
                                Text("No reels yet")
                                    .font(.headline)
                                    .foregroundStyle(.secondary)
                                Text("Your automatically generated reels will appear here")
                                    .font(.caption)
                                    .foregroundStyle(.secondary)
                                    .multilineTextAlignment(.center)
                            }
                            .padding()
                        } else {
                            // Reel grid
                            LazyVGrid(columns: [
                                GridItem(.flexible()),
                                GridItem(.flexible()),
                                GridItem(.flexible())
                            ], spacing: 2) {
                                ForEach(viewModel.reels) { reel in
                                    NavigationLink(destination: ReelDetailView(reel: reel)) {
                                        ReelThumbnail(reel: reel)
                                    }
                                }
                            }
                            .padding(.horizontal)
                        }
                    } else {
                        ProgressView()
                            .padding()
                    }
                }
            }
            .navigationTitle("Profile")
            .refreshable {
                await viewModel?.loadProfile()
            }
            .sheet(isPresented: $showReelEditor) {
                if let url = pendingReelURL,
                   let narrative = pendingNarrative,
                   let userId = authViewModel.currentUser?.id {
                    ReelEditorView(reelURL: url, narrative: narrative, userId: userId)
                        .onDisappear {
                            // Clear pending reel after editing
                            automaticReelService.pendingReelURL = nil
                            automaticReelService.pendingNarrative = nil
                            // Refresh profile to show new reel
                            Task {
                                await viewModel?.loadProfile()
                            }
                        }
                }
            }
        }
        .onAppear {
            if let userId = authViewModel.currentUser?.id, viewModel == nil {
                viewModel = ProfileViewModel(currentUserId: userId, profileUserId: userId)
                Task {
                    await viewModel?.loadProfile()
                }
            }
        }
        .onChange(of: authViewModel.currentUser?.id) { oldValue, newValue in
            if let userId = newValue, viewModel == nil {
                viewModel = ProfileViewModel(currentUserId: userId, profileUserId: userId)
                Task {
                    await viewModel?.loadProfile()
                }
            }
        }
    }
}

struct ReelThumbnail: View {
    let reel: ReelPost
    
    var body: some View {
        ZStack {
            RoundedRectangle(cornerRadius: 4)
                .fill(
                    LinearGradient(
                        colors: [.purple.opacity(0.6), .blue.opacity(0.6)],
                        startPoint: .topLeading,
                        endPoint: .bottomTrailing
                    )
                )
            
            Image(systemName: "play.circle.fill")
                .font(.title)
                .foregroundStyle(.white)
        }
        .frame(height: 120)
        .overlay(alignment: .bottomTrailing) {
            if let caption = reel.caption {
                Text(caption)
                    .font(.caption2)
                    .lineLimit(1)
                    .padding(4)
                    .background(Color.black.opacity(0.6))
                    .foregroundStyle(.white)
                    .cornerRadius(4)
                    .padding(4)
            }
        }
    }
}

struct ReelDetailView: View {
    let reel: ReelPost
    @State private var player: AVPlayer?
    
    var body: some View {
        ZStack {
            Color.black.ignoresSafeArea()
            
            if let player = player {
                VideoPlayer(player: player)
                    .onAppear {
                        player.play()
                    }
            }
        }
        .navigationBarTitleDisplayMode(.inline)
        .onAppear {
            player = AVPlayer(url: reel.reelURL)
        }
        .onDisappear {
            player?.pause()
            player = nil
        }
    }
}

