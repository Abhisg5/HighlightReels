//
//  AuthViewModel.swift
//  HighlightReels
//
//  Created by Abhi Gaddipati on 12/1/25.
//

import Foundation
import Combine

@MainActor
class AuthViewModel: ObservableObject {
    @Published var authState: AuthState = .unauthenticated
    @Published var phoneNumber: String = ""
    @Published var verificationCode: String = ""
    @Published var displayName: String = ""
    @Published var birthday: Date = Calendar.current.date(byAdding: .year, value: -25, to: Date()) ?? Date()
    @Published var currentUser: User?
    @Published var errorMessage: String?
    @Published var isLoading = false
    
    private let authService: AuthServiceProtocol
    private let backendService: BackendServiceProtocol
    
    init(
        authService: AuthServiceProtocol = ProductionAuthService(),
        backendService: BackendServiceProtocol = MockBackendService.shared
    ) {
        self.authService = authService
        self.backendService = backendService
        checkAuthState()
    }
    
    func checkAuthState() {
        Task {
            if let user = try? await authService.getCurrentUser() {
                currentUser = user
                if user.displayName.isEmpty || user.birthday == nil {
                    authState = .profileSetupRequired
                } else {
                    authState = .authenticated
                }
            } else {
                authState = .unauthenticated
            }
        }
    }
    
    func sendVerificationCode() async {
        guard !phoneNumber.isEmpty else {
            errorMessage = "Please enter a phone number"
            return
        }
        
        isLoading = true
        errorMessage = nil
        
        do {
            try await authService.sendVerificationCode(to: phoneNumber)
            authState = .verificationCodeSent
        } catch {
            errorMessage = "Failed to send verification code: \(error.localizedDescription)"
        }
        
        isLoading = false
    }
    
    func verifyCode() async {
        guard !verificationCode.isEmpty else {
            errorMessage = "Please enter the verification code"
            return
        }
        
        isLoading = true
        errorMessage = nil
        
        do {
            let isValid = try await authService.verifyCode(verificationCode, phoneNumber: phoneNumber)
            if isValid {
                authState = .verified
                // Check if user exists or needs profile setup
                if let user = try? await authService.getCurrentUser() {
                    currentUser = user
                    if user.displayName.isEmpty || user.birthday == nil {
                        authState = .profileSetupRequired
                    } else {
                        authState = .authenticated
                    }
                } else {
                    authState = .profileSetupRequired
                }
            } else {
                errorMessage = "Invalid verification code"
            }
        } catch {
            errorMessage = "Verification failed: \(error.localizedDescription)"
        }
        
        isLoading = false
    }
    
    func completeProfileSetup() async {
        guard !displayName.isEmpty else {
            errorMessage = "Please enter your name"
            return
        }
        
        isLoading = true
        errorMessage = nil
        
        do {
            let user = try await authService.createUser(
                phoneNumber: phoneNumber,
                displayName: displayName,
                birthday: birthday
            )
            currentUser = user
            authState = .authenticated
            
            // Register for push notifications after signup
            PushNotificationService.shared.registerForPushNotifications()
        } catch {
            errorMessage = "Failed to create profile: \(error.localizedDescription)"
        }
        
        isLoading = false
    }
    
    func signOut() async {
        do {
            try await authService.signOut()
            currentUser = nil
            authState = .unauthenticated
            phoneNumber = ""
            verificationCode = ""
            displayName = ""
        } catch {
            errorMessage = "Failed to sign out: \(error.localizedDescription)"
        }
    }
}

