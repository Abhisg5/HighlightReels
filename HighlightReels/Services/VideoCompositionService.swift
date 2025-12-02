//
//  VideoCompositionService.swift
//  HighlightReels
//
//  Created by Abhi Gaddipati on 12/1/25.
//

import Foundation
import AVFoundation
import UIKit
import Photos

/// Service for composing highlight reels from media items
class VideoCompositionService {
    private let photoLibraryService: PhotoLibraryService
    
    init(photoLibraryService: PhotoLibraryService) {
        self.photoLibraryService = photoLibraryService
    }
    
    /// Creates a highlight reel video from media items, narrative, and config
    func createReel(
        from media: [MediaItem],
        narrative: WeeklyNarrative,
        config: ReelConfig
    ) async throws -> URL {
        guard !media.isEmpty else {
            throw HighlightReelsError.noMediaFound
        }
        
        let composition = AVMutableComposition()
        let videoTrack = composition.addMutableTrack(
            withMediaType: .video,
            preferredTrackID: kCMPersistentTrackID_Invalid
        )
        let audioTrack = composition.addMutableTrack(
            withMediaType: .audio,
            preferredTrackID: kCMPersistentTrackID_Invalid
        )
        
        // Calculate clip duration (divide total duration by number of clips)
        let totalDuration = config.duration.timeInterval
        let clipDuration = totalDuration / Double(media.count)
        let transitionDuration: TimeInterval = 0.5
        
        var currentTime: CMTime = .zero
        var layerInstructions: [AVMutableVideoCompositionLayerInstruction] = []
        
        // Process each media item
        for (index, item) in media.enumerated() {
            let asset: AVAsset?
            
            if item.type == .video {
                asset = try await photoLibraryService.fetchVideoAsset(for: item)
            } else {
                // Convert photo to video
                asset = try await createVideoFromPhoto(item: item, duration: clipDuration)
            }
            
            guard let asset = asset,
                  let assetTrack = try await asset.loadTracks(withMediaType: .video).first else {
                continue
            }
            
            // Calculate trim time for video clips
            let actualClipDuration: CMTime
            if item.type == .video, let duration = item.duration {
                actualClipDuration = CMTime(seconds: min(duration, clipDuration), preferredTimescale: 600)
            } else {
                actualClipDuration = CMTime(seconds: clipDuration, preferredTimescale: 600)
            }
            
            // Insert video track
            let timeRange = CMTimeRange(start: .zero, duration: actualClipDuration)
            try videoTrack?.insertTimeRange(timeRange, of: assetTrack, at: currentTime)
            
            // Handle audio if available
            if let audioAssetTrack = try await asset.loadTracks(withMediaType: .audio).first {
                let audioTimeRange = CMTimeRange(start: .zero, duration: actualClipDuration)
                try audioTrack?.insertTimeRange(audioTimeRange, of: audioAssetTrack, at: currentTime)
            }
            
            // Create layer instruction for transform and opacity
            let layerInstruction = AVMutableVideoCompositionLayerInstruction(assetTrack: videoTrack!)
            
            // Apply transform to fit vertical 9:16 aspect ratio
            let transform = calculateTransform(
                assetSize: try await assetTrack.load(.naturalSize),
                containerSize: CGSize(width: 1080, height: 1920)
            )
            layerInstruction.setTransform(transform, at: .zero)
            
            // Add crossfade transition (except for first clip)
            if index > 0 {
                let fadeStart = CMTimeSubtract(currentTime, CMTime(seconds: transitionDuration, preferredTimescale: 600))
                layerInstruction.setOpacityRamp(
                    fromStartOpacity: 0.0,
                    toEndOpacity: 1.0,
                    timeRange: CMTimeRange(
                        start: fadeStart,
                        duration: CMTime(seconds: transitionDuration, preferredTimescale: 600)
                    )
                )
            }
            
            // Fade out at the end (except for last clip)
            if index < media.count - 1 {
                let fadeEnd = CMTimeAdd(currentTime, actualClipDuration)
                let fadeStart = CMTimeSubtract(fadeEnd, CMTime(seconds: transitionDuration, preferredTimescale: 600))
                layerInstruction.setOpacityRamp(
                    fromStartOpacity: 1.0,
                    toEndOpacity: 0.0,
                    timeRange: CMTimeRange(
                        start: fadeStart,
                        duration: CMTime(seconds: transitionDuration, preferredTimescale: 600)
                    )
                )
            }
            
            layerInstructions.append(layerInstruction)
            currentTime = CMTimeAdd(currentTime, actualClipDuration)
        }
        
        // Create video composition with instructions
        let videoComposition = AVMutableVideoComposition()
        videoComposition.renderSize = CGSize(width: 1080, height: 1920)
        videoComposition.frameDuration = CMTime(value: 1, timescale: 30)
        
        let instruction = AVMutableVideoCompositionInstruction()
        instruction.timeRange = CMTimeRange(start: .zero, duration: currentTime)
        instruction.layerInstructions = layerInstructions
        videoComposition.instructions = [instruction]
        
        // Add caption overlays
        addCaptionOverlays(
            to: videoComposition,
            narrative: narrative,
            media: media,
            totalDuration: currentTime,
            clipDuration: clipDuration
        )
        
        // Export to file
        let outputURL = FileManager.default.temporaryDirectory
            .appendingPathComponent(UUID().uuidString)
            .appendingPathExtension("mov")
        
        let exportSession = AVAssetExportSession(
            asset: composition,
            presetName: AVAssetExportPresetHighestQuality
        )
        exportSession?.outputURL = outputURL
        exportSession?.outputFileType = .mov
        exportSession?.videoComposition = videoComposition
        
        await exportSession?.export()
        
        guard let session = exportSession,
              session.status == .completed,
              let url = session.outputURL else {
            throw HighlightReelsError.exportFailed(
                exportSession?.error?.localizedDescription ?? "Unknown error"
            )
        }
        
        return url
    }
    
    /// Creates a video from a photo by displaying it for a duration
    private func createVideoFromPhoto(item: MediaItem, duration: TimeInterval) async throws -> AVAsset {
        guard let imageData = try await photoLibraryService.fetchImageData(for: item),
              let image = UIImage(data: imageData) else {
            throw HighlightReelsError.videoCompositionFailed("Failed to load image")
        }
        
        let videoSize = CGSize(width: 1080, height: 1920)
        let outputURL = FileManager.default.temporaryDirectory
            .appendingPathComponent("photo_\(item.id.uuidString).mov")
        
        // Remove existing file if present
        try? FileManager.default.removeItem(at: outputURL)
        
        // Create video writer
        guard let writer = try? AVAssetWriter(outputURL: outputURL, fileType: .mov) else {
            throw HighlightReelsError.videoCompositionFailed("Failed to create video writer")
        }
        
        let videoSettings: [String: Any] = [
            AVVideoCodecKey: AVVideoCodecType.h264,
            AVVideoWidthKey: videoSize.width,
            AVVideoHeightKey: videoSize.height
        ]
        
        let writerInput = AVAssetWriterInput(mediaType: .video, outputSettings: videoSettings)
        writer.add(writerInput)
        
        let adaptor = AVAssetWriterInputPixelBufferAdaptor(
            assetWriterInput: writerInput,
            sourcePixelBufferAttributes: [
                kCVPixelBufferPixelFormatTypeKey as String: kCVPixelFormatType_32ARGB
            ]
        )
        
        guard writer.startWriting() else {
            throw HighlightReelsError.videoCompositionFailed("Failed to start writing")
        }
        
        writer.startSession(atSourceTime: .zero)
        
        // Scale image to fit video size
        let scaledImage = image.scaled(toFill: videoSize)
        guard let pixelBuffer = createPixelBuffer(from: scaledImage, size: videoSize) else {
            throw HighlightReelsError.videoCompositionFailed("Failed to create pixel buffer")
        }
        
        // Write frames for the duration
        let frameDuration = CMTime(value: 1, timescale: 30)
        let frameCount = Int(duration * 30)
        
        for frameIndex in 0..<frameCount {
            let presentationTime = CMTimeMultiply(frameDuration, multiplier: Int32(frameIndex))
            
            while !writerInput.isReadyForMoreMediaData {
                try await Task.sleep(nanoseconds: 10_000_000) // 10ms
            }
            
            adaptor.append(pixelBuffer, withPresentationTime: presentationTime)
        }
        
        writerInput.markAsFinished()
        await writer.finishWriting()
        
        guard writer.status == .completed else {
            throw HighlightReelsError.videoCompositionFailed(
                writer.error?.localizedDescription ?? "Failed to write video"
            )
        }
        
        return AVAsset(url: outputURL)
    }
    
    /// Creates a pixel buffer from a UIImage
    private func createPixelBuffer(from image: UIImage, size: CGSize) -> CVPixelBuffer? {
        let attrs = [
            kCVPixelBufferCGImageCompatibilityKey: kCFBooleanTrue!,
            kCVPixelBufferCGBitmapContextCompatibilityKey: kCFBooleanTrue!
        ] as CFDictionary
        
        var pixelBuffer: CVPixelBuffer?
        let status = CVPixelBufferCreate(
            kCFAllocatorDefault,
            Int(size.width),
            Int(size.height),
            kCVPixelFormatType_32ARGB,
            attrs,
            &pixelBuffer
        )
        
        guard status == kCVReturnSuccess, let buffer = pixelBuffer else {
            return nil
        }
        
        CVPixelBufferLockBaseAddress(buffer, [])
        defer { CVPixelBufferUnlockBaseAddress(buffer, []) }
        
        let context = CGContext(
            data: CVPixelBufferGetBaseAddress(buffer),
            width: Int(size.width),
            height: Int(size.height),
            bitsPerComponent: 8,
            bytesPerRow: CVPixelBufferGetBytesPerRow(buffer),
            space: CGColorSpaceCreateDeviceRGB(),
            bitmapInfo: CGImageAlphaInfo.noneSkipFirst.rawValue
        )
        
        context?.draw(image.cgImage!, in: CGRect(origin: .zero, size: size))
        
        return buffer
    }
    
    /// Calculates transform to fit asset into container with 9:16 aspect ratio
    private func calculateTransform(assetSize: CGSize, containerSize: CGSize) -> CGAffineTransform {
        let assetAspect = assetSize.width / assetSize.height
        let containerAspect = containerSize.width / containerSize.height
        
        var scale: CGFloat
        var translation = CGPoint.zero
        
        if assetAspect > containerAspect {
            // Asset is wider - fit to height
            scale = containerSize.height / assetSize.height
            let scaledWidth = assetSize.width * scale
            translation.x = (containerSize.width - scaledWidth) / 2
        } else {
            // Asset is taller - fit to width
            scale = containerSize.width / assetSize.width
            let scaledHeight = assetSize.height * scale
            translation.y = (containerSize.height - scaledHeight) / 2
        }
        
        return CGAffineTransform(scaleX: scale, y: scale)
            .translatedBy(x: translation.x / scale, y: translation.y / scale)
    }
    
    /// Adds caption overlays to the video composition
    private func addCaptionOverlays(
        to composition: AVMutableVideoComposition,
        narrative: WeeklyNarrative,
        media: [MediaItem],
        totalDuration: CMTime,
        clipDuration: TimeInterval
    ) {
        // Create a parent layer for all overlays
        let parentLayer = CALayer()
        let videoLayer = CALayer()
        parentLayer.addSublayer(videoLayer)
        
        let videoSize = CGSize(width: 1080, height: 1920)
        parentLayer.frame = CGRect(origin: .zero, size: videoSize)
        videoLayer.frame = CGRect(origin: .zero, size: videoSize)
        
        // Add intro text at the beginning
        if !narrative.intro.isEmpty {
            let introLayer = createTextLayer(
                text: narrative.intro,
                frame: CGRect(x: 0, y: videoSize.height * 0.8, width: videoSize.width, height: 100),
                duration: 2.0,
                startTime: 0.0
            )
            parentLayer.addSublayer(introLayer)
        }
        
        // Add captions for each clip
        for (index, item) in media.enumerated() {
            let caption = narrative.perClipCaptions[item.id.uuidString] ?? ""
            if !caption.isEmpty {
                let startTime = Double(index) * clipDuration
                let captionLayer = createTextLayer(
                    text: caption,
                    frame: CGRect(x: 0, y: videoSize.height * 0.85, width: videoSize.width, height: 80),
                    duration: clipDuration,
                    startTime: startTime
                )
                parentLayer.addSublayer(captionLayer)
            }
        }
        
        // Add outro text at the end
        if !narrative.outro.isEmpty {
            let outroStartTime = CMTimeGetSeconds(totalDuration) - 2.0
            let outroLayer = createTextLayer(
                text: narrative.outro,
                frame: CGRect(x: 0, y: videoSize.height * 0.8, width: videoSize.width, height: 100),
                duration: 2.0,
                startTime: max(0, outroStartTime)
            )
            parentLayer.addSublayer(outroLayer)
        }
        
        // Use Core Animation tool for composition
        composition.animationTool = AVVideoCompositionCoreAnimationTool(
            postProcessingAsVideoLayer: videoLayer,
            in: parentLayer
        )
    }
    
    /// Creates a text layer with fade in/out animations
    private func createTextLayer(
        text: String,
        frame: CGRect,
        duration: TimeInterval,
        startTime: TimeInterval
    ) -> CALayer {
        let textLayer = CATextLayer()
        textLayer.string = text
        textLayer.fontSize = 48
        textLayer.foregroundColor = UIColor.white.cgColor
        textLayer.alignmentMode = .center
        textLayer.frame = frame
        textLayer.isWrapped = true
        
        // Fade in
        let fadeIn = CABasicAnimation(keyPath: "opacity")
        fadeIn.fromValue = 0.0
        fadeIn.toValue = 1.0
        fadeIn.duration = 0.3
        fadeIn.beginTime = startTime
        fadeIn.fillMode = .forwards
        fadeIn.isRemovedOnCompletion = false
        
        // Fade out
        let fadeOut = CABasicAnimation(keyPath: "opacity")
        fadeOut.fromValue = 1.0
        fadeOut.toValue = 0.0
        fadeOut.duration = 0.3
        fadeOut.beginTime = startTime + duration - 0.3
        fadeOut.fillMode = .forwards
        fadeOut.isRemovedOnCompletion = false
        
        // Add shadow for readability
        textLayer.shadowColor = UIColor.black.cgColor
        textLayer.shadowOffset = CGSize(width: 2, height: 2)
        textLayer.shadowOpacity = 0.8
        textLayer.shadowRadius = 4
        
        textLayer.add(fadeIn, forKey: "fadeIn")
        textLayer.add(fadeOut, forKey: "fadeOut")
        
        return textLayer
    }
}

// Helper extension for UIImage scaling
extension UIImage {
    func scaled(toFill size: CGSize) -> UIImage {
        let scale = max(size.width / self.size.width, size.height / self.size.height)
        let scaledSize = CGSize(
            width: self.size.width * scale,
            height: self.size.height * scale
        )
        
        UIGraphicsBeginImageContextWithOptions(size, false, 0.0)
        let origin = CGPoint(
            x: (size.width - scaledSize.width) / 2,
            y: (size.height - scaledSize.height) / 2
        )
        self.draw(in: CGRect(origin: origin, size: scaledSize))
        let scaledImage = UIGraphicsGetImageFromCurrentImageContext()
        UIGraphicsEndImageContext()
        
        return scaledImage ?? self
    }
}

