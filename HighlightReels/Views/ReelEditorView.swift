//
//  ReelEditorView.swift
//  HighlightReels
//
//  Created by Abhi Gaddipati on 12/1/25.
//

import SwiftUI
import AVKit

struct ReelEditorView: View {
    let reelURL: URL
    let narrative: WeeklyNarrative
    let userId: String
    @StateObject private var viewModel: ReelEditorViewModel
    @Environment(\.dismiss) var dismiss
    @State private var player: AVPlayer?
    @State private var showShareSheet = false
    
    init(reelURL: URL, narrative: WeeklyNarrative, userId: String) {
        self.reelURL = reelURL
        self.narrative = narrative
        self.userId = userId
        _viewModel = StateObject(wrappedValue: ReelEditorViewModel(userId: userId))
    }
    
    var body: some View {
        NavigationStack {
            ZStack {
                Color.black.ignoresSafeArea()
                
                VStack {
                    // Video player
                    if let player = player {
                        VideoPlayer(player: player)
                            .frame(height: UIScreen.main.bounds.height * 0.6)
                            .onAppear {
                                player.play()
                            }
                    }
                    
                    // Caption input
                    VStack(alignment: .leading, spacing: 8) {
                        Text("Caption")
                            .font(.headline)
                            .foregroundStyle(.white)
                        
                        TextField("Write a caption...", text: $viewModel.caption, axis: .vertical)
                            .padding()
                            .background(Color(.systemGray6))
                            .cornerRadius(12)
                            .lineLimit(3...6)
                    }
                    .padding()
                    
                    // Action buttons
                    HStack(spacing: 16) {
                        Button("Share") {
                            showShareSheet = true
                        }
                        .frame(maxWidth: .infinity)
                        .padding()
                        .background(Color.blue)
                        .foregroundStyle(.white)
                        .cornerRadius(12)
                        
                        Button(viewModel.isPublishing ? "Publishing..." : "Post") {
                            Task {
                                await viewModel.publishReel()
                                if viewModel.publishSuccess {
                                    dismiss()
                                }
                            }
                        }
                        .frame(maxWidth: .infinity)
                        .padding()
                        .background(
                            LinearGradient(
                                colors: viewModel.isPublishing ? [.gray, .gray] : [.purple, .blue],
                                startPoint: .leading,
                                endPoint: .trailing
                            )
                        )
                        .foregroundStyle(.white)
                        .cornerRadius(12)
                        .disabled(viewModel.isPublishing)
                    }
                    .padding()
                    
                    if let error = viewModel.errorMessage {
                        Text(error)
                            .font(.caption)
                            .foregroundStyle(.red)
                            .padding(.horizontal)
                    }
                }
            }
            .navigationTitle("Edit Reel")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .navigationBarTrailing) {
                    Button("Done") {
                        dismiss()
                    }
                }
            }
            .onAppear {
                viewModel.reelURL = reelURL
                viewModel.narrative = narrative
                player = AVPlayer(url: reelURL)
            }
            .onDisappear {
                player?.pause()
                player = nil
            }
            .sheet(isPresented: $showShareSheet) {
                ShareSheet(items: [reelURL])
            }
        }
    }
}

