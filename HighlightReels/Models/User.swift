//
//  User.swift
//  HighlightReels
//
//  Created by Abhi Gaddipati on 12/1/25.
//

import Foundation

/// User profile model
struct User: Identifiable, Codable {
    let id: String // Phone number or UUID
    let phoneNumber: String
    var displayName: String
    var birthday: Date?
    var createdAt: Date
    var lastReelGeneratedAt: Date?
    
    init(
        id: String = UUID().uuidString,
        phoneNumber: String,
        displayName: String,
        birthday: Date? = nil,
        createdAt: Date = Date(),
        lastReelGeneratedAt: Date? = nil
    ) {
        self.id = id
        self.phoneNumber = phoneNumber
        self.displayName = displayName
        self.birthday = birthday
        self.createdAt = createdAt
        self.lastReelGeneratedAt = lastReelGeneratedAt
    }
}

/// Authentication state
enum AuthState {
    case unauthenticated
    case phoneNumberEntered
    case verificationCodeSent
    case verified
    case profileSetupRequired
    case authenticated
}

