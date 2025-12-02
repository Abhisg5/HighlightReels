//
//  ReelPreviewViewModel.swift
//  HighlightReels
//
//  Created by Abhi Gaddipati on 12/1/25.
//

import Foundation
import Combine
import SwiftUI
import PhotosUI
import Photos

@MainActor
class ReelPreviewViewModel: ObservableObject {
    @Published var isSaving = false
    @Published var saveError: String?
    @Published var saveSuccess = false
    
    func saveToPhotos(url: URL) async {
        // Check and request permission if needed
        if PHPhotoLibrary.authorizationStatus(for: .addOnly) != .authorized {
            let status = await PHPhotoLibrary.requestAuthorization(for: .addOnly)
            guard status == .authorized else {
                saveError = "Photo library permission denied"
                return
            }
        }
        
        isSaving = true
        saveError = nil
        saveSuccess = false
        
        do {
            try await PHPhotoLibrary.shared().performChanges {
                PHAssetChangeRequest.creationRequestForAssetFromVideo(atFileURL: url)
            }
            saveSuccess = true
        } catch {
            saveError = error.localizedDescription
        }
        
        isSaving = false
    }
}

