//
//  HomeFeedView.swift
//  HighlightReels
//
//  Created by Abhi Gaddipati on 12/1/25.
//

import SwiftUI
import AVKit

struct HomeFeedView: View {
    @EnvironmentObject var authViewModel: AuthViewModel
    @State private var viewModel: FeedViewModel?
    
    var body: some View {
        NavigationStack {
            ScrollView {
                if let viewModel = viewModel {
                    if viewModel.isLoading && viewModel.reels.isEmpty {
                        ProgressView()
                            .padding()
                    } else if viewModel.reels.isEmpty {
                        VStack(spacing: 16) {
                            Image(systemName: "person.2.fill")
                                .font(.system(size: 60))
                                .foregroundStyle(.secondary)
                            Text("No highlights yet")
                                .font(.headline)
                                .foregroundStyle(.secondary)
                            Text("Follow users to see their weekly highlights here")
                                .font(.caption)
                                .foregroundStyle(.secondary)
                                .multilineTextAlignment(.center)
                        }
                        .padding()
                    } else {
                        LazyVStack(spacing: 24) {
                            ForEach(viewModel.reels) { reel in
                                ReelFeedCard(reel: reel)
                            }
                        }
                        .padding()
                    }
                } else {
                    ProgressView()
                        .padding()
                }
            }
            .refreshable {
                await viewModel?.refreshFeed()
            }
            .navigationTitle("Home")
            .onAppear {
                if let userId = authViewModel.currentUser?.id, viewModel == nil {
                    viewModel = FeedViewModel(currentUserId: userId)
                    Task {
                        await viewModel?.loadFeed()
                    }
                }
            }
            .onChange(of: authViewModel.currentUser?.id) { oldValue, newValue in
                if let userId = newValue, viewModel == nil {
                    viewModel = FeedViewModel(currentUserId: userId)
                    Task {
                        await viewModel?.loadFeed()
                    }
                }
            }
        }
    }
}

struct ReelFeedCard: View {
    let reel: ReelPost
    @State private var player: AVPlayer?
    @State private var isPlaying = false
    
    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            // User info
            HStack {
                Image(systemName: "person.circle.fill")
                    .font(.title2)
                    .foregroundStyle(.purple)
                Text("User") // TODO: Load user name
                    .font(.headline)
                Spacer()
            }
            
            // Video player
            if let player = player {
                VideoPlayer(player: player)
                    .frame(height: 400)
                    .cornerRadius(12)
                    .onTapGesture {
                        if isPlaying {
                            player.pause()
                        } else {
                            player.play()
                        }
                        isPlaying.toggle()
                    }
            } else {
                RoundedRectangle(cornerRadius: 12)
                    .fill(Color.gray.opacity(0.3))
                    .frame(height: 400)
                    .overlay {
                        ProgressView()
                    }
            }
            
            // Caption
            if let caption = reel.caption {
                Text(caption)
                    .font(.body)
                    .padding(.horizontal, 4)
            }
            
            // Engagement (likes, comments - TODO)
            HStack {
                Button(action: {}) {
                    Image(systemName: "heart")
                        .font(.title3)
                }
                Button(action: {}) {
                    Image(systemName: "bubble.right")
                        .font(.title3)
                }
                Spacer()
            }
            .foregroundStyle(.primary)
        }
        .padding()
        .background(Color(.systemBackground))
        .cornerRadius(16)
        .shadow(radius: 2)
        .onAppear {
            player = AVPlayer(url: reel.reelURL)
            player?.play()
            isPlaying = true
        }
        .onDisappear {
            player?.pause()
            player = nil
        }
    }
}

