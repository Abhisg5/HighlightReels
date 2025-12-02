//
//  PhotoLibraryService.swift
//  HighlightReels
//
//  Created by Abhi Gaddipati on 12/1/25.
//

import Foundation
import Photos
import PhotosUI

/// Service for fetching photos and videos from the user's photo library
class PhotoLibraryService {
    private let imageManager = PHImageManager.default()
    
    /// Fetches media items from the specified date range
    func fetchMediaItems(in dateRange: DateInterval) async throws -> [MediaItem] {
        guard PHPhotoLibrary.authorizationStatus(for: .readWrite) == .authorized ||
              PHPhotoLibrary.authorizationStatus(for: .readWrite) == .limited else {
            throw HighlightReelsError.permissionDenied("Photos")
        }
        
        let fetchOptions = PHFetchOptions()
        fetchOptions.sortDescriptors = [NSSortDescriptor(key: "creationDate", ascending: false)]
        fetchOptions.predicate = NSPredicate(
            format: "creationDate >= %@ AND creationDate <= %@",
            dateRange.start as NSDate,
            dateRange.end as NSDate
        )
        
        // Fetch photos and videos
        let photos = PHAsset.fetchAssets(with: .image, options: fetchOptions)
        let videos = PHAsset.fetchAssets(with: .video, options: fetchOptions)
        
        var mediaItems: [MediaItem] = []
        
        // Process photos
        photos.enumerateObjects { asset, _, _ in
            let item = self.mediaItem(from: asset, type: .photo)
            mediaItems.append(item)
        }
        
        // Process videos
        videos.enumerateObjects { asset, _, _ in
            let item = self.mediaItem(from: asset, type: .video)
            mediaItems.append(item)
        }
        
        // Filter out screenshots (they're included in photos but we want to tag them separately)
        // Note: PHAsset doesn't directly expose screenshot detection, so we'll use heuristics
        // For now, we'll mark items as screenshots based on filename or other metadata if available
        // TODO: Improve screenshot detection using asset resources or other methods
        
        return mediaItems
    }
    
    private func mediaItem(from asset: PHAsset, type: MediaItem.MediaType) -> MediaItem {
        let isScreenshot = asset.mediaSubtypes.contains(.photoScreenshot)
        let actualType: MediaItem.MediaType = isScreenshot ? .screenshot : type
        
        // Check if asset represents a burst photo
        // Burst photos don't have a direct mediaSubtype, so we check burstIdentifier
        let isBurst = asset.burstIdentifier != nil
        
        return MediaItem(
            assetIdentifier: asset.localIdentifier,
            type: actualType,
            creationDate: asset.creationDate ?? Date(),
            duration: type == .video ? asset.duration : nil,
            isLivePhoto: asset.mediaSubtypes.contains(.photoLive),
            isBurst: isBurst,
            isFavorite: asset.isFavorite
        )
    }
    
    /// Fetches the actual image/video data for a media item
    func fetchImageData(for mediaItem: MediaItem, targetSize: CGSize = CGSize(width: 1080, height: 1920)) async throws -> Data? {
        guard let asset = PHAsset.fetchAssets(withLocalIdentifiers: [mediaItem.assetIdentifier], options: nil).firstObject else {
            return nil
        }
        
        let options = PHImageRequestOptions()
        options.deliveryMode = .highQualityFormat
        options.isSynchronous = false
        options.isNetworkAccessAllowed = true
        
        switch mediaItem.type {
        case .photo, .screenshot:
            return try await withCheckedThrowingContinuation { continuation in
                imageManager.requestImage(
                    for: asset,
                    targetSize: targetSize,
                    contentMode: .aspectFill,
                    options: options
                ) { image, _ in
                    if let image = image,
                       let data = image.jpegData(compressionQuality: 0.8) {
                        continuation.resume(returning: data)
                    } else {
                        continuation.resume(returning: nil)
                    }
                }
            }
        case .video:
            // For videos, we'll return nil here and handle video export separately
            // This method is primarily for image previews
            return nil
        }
    }
    
    /// Gets the AVAsset for a video media item
    func fetchVideoAsset(for mediaItem: MediaItem) async throws -> AVAsset? {
        guard mediaItem.type == .video else { return nil }
        guard let asset = PHAsset.fetchAssets(withLocalIdentifiers: [mediaItem.assetIdentifier], options: nil).firstObject else {
            return nil
        }
        
        let options = PHVideoRequestOptions()
        options.deliveryMode = .highQualityFormat
        options.isNetworkAccessAllowed = true
        
        return try await withCheckedThrowingContinuation { continuation in
            imageManager.requestAVAsset(forVideo: asset, options: options) { avAsset, _, _ in
                continuation.resume(returning: avAsset)
            }
        }
    }
}

import AVFoundation

