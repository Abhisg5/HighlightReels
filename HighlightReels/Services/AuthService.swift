//
//  AuthService.swift
//  HighlightReels
//
//  Created by Abhi Gaddipati on 12/1/25.
//

import Foundation
import Combine

/// Protocol for authentication service (can be swapped with Firebase, custom backend, etc.)
protocol AuthServiceProtocol {
    func sendVerificationCode(to phoneNumber: String) async throws
    func verifyCode(_ code: String, phoneNumber: String) async throws -> Bool
    func createUser(phoneNumber: String, displayName: String, birthday: Date?) async throws -> User
    func getCurrentUser() async throws -> User?
    func signOut() async throws
    func updateUser(_ user: User) async throws
}

/// Production-ready authentication service
class ProductionAuthService: AuthServiceProtocol {
    @Published var currentUser: User?
    private let smsService: SMSServiceProtocol
    private let backendService: BackendServiceProtocol
    private let userDefaults = UserDefaults.standard
    private let currentUserIdKey = "currentUserId"
    
    init(
        smsService: SMSServiceProtocol = MockSMSService(), // Can be swapped with TwilioSMSService
        backendService: BackendServiceProtocol = MockBackendService.shared
    ) {
        self.smsService = smsService
        self.backendService = backendService
        Task {
            await loadCurrentUser()
        }
    }
    
    func sendVerificationCode(to phoneNumber: String) async throws {
        _ = try await smsService.sendVerificationCode(to: phoneNumber)
    }
    
    func verifyCode(_ code: String, phoneNumber: String) async throws -> Bool {
        return try await smsService.verifyCode(code, phoneNumber: phoneNumber)
    }
    
    func createUser(phoneNumber: String, displayName: String, birthday: Date?) async throws -> User {
        let user = User(
            id: UUID().uuidString,
            phoneNumber: phoneNumber,
            displayName: displayName,
            birthday: birthday
        )
        
        try await backendService.createUser(user)
        await saveCurrentUser(user)
        currentUser = user
        return user
    }
    
    func getCurrentUser() async throws -> User? {
        if let user = currentUser {
            return user
        }
        
        // Try to load from backend
        if let userId = userDefaults.string(forKey: currentUserIdKey) {
            if let user = try? await backendService.getUser(userId: userId) {
                currentUser = user
                return user
            }
        }
        
        return nil
    }
    
    func updateUser(_ user: User) async throws {
        try await backendService.updateUser(user)
        await saveCurrentUser(user)
        currentUser = user
    }
    
    func signOut() async throws {
        currentUser = nil
        userDefaults.removeObject(forKey: currentUserIdKey)
    }
    
    private func saveCurrentUser(_ user: User) async {
        userDefaults.set(user.id, forKey: currentUserIdKey)
        // Also save user data locally for offline access
        if let encoded = try? JSONEncoder().encode(user) {
            userDefaults.set(encoded, forKey: "currentUserData")
        }
    }
    
    private func loadCurrentUser() async {
        // Try to load from local storage first
        if let data = userDefaults.data(forKey: "currentUserData"),
           let user = try? JSONDecoder().decode(User.self, from: data) {
            currentUser = user
            // Then sync with backend
            if let updatedUser = try? await backendService.getUser(userId: user.id) {
                currentUser = updatedUser
            }
        }
    }
}

/// Mock implementation for development
class MockAuthService: ProductionAuthService {
    override init(
        smsService: SMSServiceProtocol = MockSMSService(),
        backendService: BackendServiceProtocol = MockBackendService.shared
    ) {
        super.init(smsService: smsService, backendService: backendService)
    }
}

