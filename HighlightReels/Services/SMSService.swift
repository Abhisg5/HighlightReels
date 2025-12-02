//
//  SMSService.swift
//  HighlightReels
//
//  Created by Abhi Gaddipati on 12/1/25.
//

import Foundation

/// Protocol for SMS verification service
protocol SMSServiceProtocol {
    func sendVerificationCode(to phoneNumber: String) async throws -> String
    func verifyCode(_ code: String, phoneNumber: String) async throws -> Bool
}

/// Production implementation using Twilio
/// Supports both phone numbers and Messaging Service (which can use Sender IDs)
class TwilioSMSService: SMSServiceProtocol {
    private let accountSID: String
    private let authToken: String
    private let fromNumber: String? // Phone number (e.g., "+1234567890")
    private let messagingServiceSID: String? // Messaging Service SID (can use Sender IDs)
    private let apiURL: String
    
    // Store verification codes temporarily (in production, use Redis or database)
    private var verificationCodes: [String: (code: String, expiresAt: Date)] = [:]
    
    /// Initialize with phone number (works globally, ~$1/month + $0.0079/SMS)
    init(accountSID: String, authToken: String, fromNumber: String) {
        self.accountSID = accountSID
        self.authToken = authToken
        self.fromNumber = fromNumber
        self.messagingServiceSID = nil
        self.apiURL = "https://api.twilio.com/2010-04-01/Accounts/\(accountSID)/Messages.json"
    }
    
    /// Initialize with Messaging Service (can use Sender IDs in supported regions, cheaper)
    /// Note: Sender IDs only work in certain regions (India, parts of Asia). US/Canada require phone numbers.
    init(accountSID: String, authToken: String, messagingServiceSID: String) {
        self.accountSID = accountSID
        self.authToken = authToken
        self.fromNumber = nil
        self.messagingServiceSID = messagingServiceSID
        self.apiURL = "https://api.twilio.com/2010-04-01/Accounts/\(accountSID)/Messages.json"
    }
    
    func sendVerificationCode(to phoneNumber: String) async throws -> String {
        // Generate 6-digit code
        let code = String(format: "%06d", Int.random(in: 100000...999999))
        let expiresAt = Date().addingTimeInterval(300) // 5 minutes
        
        // Store code
        verificationCodes[phoneNumber] = (code, expiresAt)
        
        // Format phone number for Twilio (E.164 format)
        let formattedNumber = formatPhoneNumber(phoneNumber)
        
        // Create message body
        let message = "Your HighlightReels verification code is: \(code). Valid for 5 minutes."
        
        // Create request
        var request = URLRequest(url: URL(string: apiURL)!)
        request.httpMethod = "POST"
        request.setValue("Basic \(createBasicAuth())", forHTTPHeaderField: "Authorization")
        request.setValue("application/x-www-form-urlencoded", forHTTPHeaderField: "Content-Type")
        
        // Build request body - use Messaging Service if available, otherwise use phone number
        var bodyComponents = ["To=\(formattedNumber)", "Body=\(message)"]
        
        if let messagingServiceSID = messagingServiceSID {
            // Use Messaging Service (can use Sender IDs in supported regions)
            bodyComponents.append("MessagingServiceSid=\(messagingServiceSID)")
        } else if let fromNumber = fromNumber {
            // Use phone number directly
            bodyComponents.append("From=\(fromNumber)")
        } else {
            throw HighlightReelsError.aiServiceError("Either fromNumber or messagingServiceSID must be provided")
        }
        
        let body = bodyComponents.joined(separator: "&")
        request.httpBody = body.data(using: .utf8)
        
        // Send request
        let (_, response) = try await URLSession.shared.data(for: request)
        
        guard let httpResponse = response as? HTTPURLResponse,
              (200...299).contains(httpResponse.statusCode) else {
            throw HighlightReelsError.aiServiceError("Failed to send SMS")
        }
        
        return code
    }
    
    func verifyCode(_ code: String, phoneNumber: String) async throws -> Bool {
        guard let stored = verificationCodes[phoneNumber] else {
            return false
        }
        
        // Check expiration
        if stored.expiresAt < Date() {
            verificationCodes.removeValue(forKey: phoneNumber)
            return false
        }
        
        // Verify code
        let isValid = stored.code == code
        if isValid {
            verificationCodes.removeValue(forKey: phoneNumber)
        }
        
        return isValid
    }
    
    private func formatPhoneNumber(_ number: String) -> String {
        // Remove all non-digit characters
        let digits = number.filter { $0.isNumber }
        
        // If doesn't start with +, assume US number and add +1
        if !digits.hasPrefix("+") {
            if digits.count == 10 {
                return "+1\(digits)"
            } else if digits.count == 11 && digits.hasPrefix("1") {
                return "+\(digits)"
            }
        }
        
        return digits.hasPrefix("+") ? digits : "+\(digits)"
    }
    
    private func createBasicAuth() -> String {
        let credentials = "\(accountSID):\(authToken)"
        return Data(credentials.utf8).base64EncodedString()
    }
}

/// Mock implementation for development
class MockSMSService: SMSServiceProtocol {
    private var verificationCodes: [String: (code: String, expiresAt: Date)] = [:]
    
    func sendVerificationCode(to phoneNumber: String) async throws -> String {
        try await Task.sleep(nanoseconds: 1_000_000_000)
        
        let code = String(format: "%06d", Int.random(in: 100000...999999))
        let expiresAt = Date().addingTimeInterval(300)
        
        verificationCodes[phoneNumber] = (code, expiresAt)
        
        // Log to console for development
        print("📱 SMS Verification Code for \(phoneNumber): \(code)")
        print("💡 In production, this would be sent via Twilio")
        
        return code
    }
    
    func verifyCode(_ code: String, phoneNumber: String) async throws -> Bool {
        try await Task.sleep(nanoseconds: 500_000_000)
        
        guard let stored = verificationCodes[phoneNumber] else {
            return false
        }
        
        if stored.expiresAt < Date() {
            verificationCodes.removeValue(forKey: phoneNumber)
            return false
        }
        
        let isValid = stored.code == code
        if isValid {
            verificationCodes.removeValue(forKey: phoneNumber)
        }
        
        return isValid
    }
}

