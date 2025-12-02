//
//  ReelPreviewView.swift
//  HighlightReels
//
//  Created by Abhi Gaddipati on 12/1/25.
//

import SwiftUI
import AVKit

struct ReelPreviewView: View {
    let reelURL: URL
    let narrative: WeeklyNarrative?
    @StateObject private var viewModel = ReelPreviewViewModel()
    @State private var player: AVPlayer?
    @State private var showShareSheet = false
    
    var body: some View {
        ZStack {
            Color.black.ignoresSafeArea()
            
            VStack(spacing: 20) {
                // Video player
                if let player = player {
                    VideoPlayer(player: player)
                        .frame(height: UIScreen.main.bounds.height * 0.7)
                        .onAppear {
                            player.play()
                        }
                } else {
                    ProgressView()
                        .frame(height: UIScreen.main.bounds.height * 0.7)
                }
                
                // Narrative info
                if let narrative = narrative {
                    VStack(spacing: 8) {
                        Text("Suggested Music: \(narrative.suggestedMusicVibe)")
                            .font(.caption)
                            .foregroundStyle(.secondary)
                    }
                    .padding(.horizontal)
                }
                
                // Action buttons
                HStack(spacing: 16) {
                    // Save to Photos
                    Button(action: {
                        Task {
                            await viewModel.saveToPhotos(url: reelURL)
                        }
                    }) {
                        HStack {
                            Image(systemName: viewModel.saveSuccess ? "checkmark.circle.fill" : "square.and.arrow.down")
                            Text(viewModel.saveSuccess ? "Saved!" : "Save to Photos")
                        }
                        .frame(maxWidth: .infinity)
                        .padding()
                        .background(Color.blue)
                        .foregroundStyle(.white)
                        .cornerRadius(12)
                    }
                    .disabled(viewModel.isSaving)
                    
                    // Share
                    Button(action: {
                        showShareSheet = true
                    }) {
                        HStack {
                            Image(systemName: "square.and.arrow.up")
                            Text("Share")
                        }
                        .frame(maxWidth: .infinity)
                        .padding()
                        .background(Color.purple)
                        .foregroundStyle(.white)
                        .cornerRadius(12)
                    }
                }
                .padding(.horizontal)
                
                if let error = viewModel.saveError {
                    Text(error)
                        .font(.caption)
                        .foregroundStyle(.red)
                        .padding(.horizontal)
                }
            }
        }
        .navigationTitle("Your Reel")
        .navigationBarTitleDisplayMode(.inline)
        .onAppear {
            player = AVPlayer(url: reelURL)
            NotificationCenter.default.addObserver(
                forName: .AVPlayerItemDidPlayToEndTime,
                object: player?.currentItem,
                queue: .main
            ) { _ in
                player?.seek(to: .zero)
                player?.play()
            }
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

// Share sheet wrapper
struct ShareSheet: UIViewControllerRepresentable {
    let items: [Any]
    
    func makeUIViewController(context: Context) -> UIActivityViewController {
        let controller = UIActivityViewController(activityItems: items, applicationActivities: nil)
        return controller
    }
    
    func updateUIViewController(_ uiViewController: UIActivityViewController, context: Context) {}
}

