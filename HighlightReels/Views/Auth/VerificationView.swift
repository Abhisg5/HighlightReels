//
//  VerificationView.swift
//  HighlightReels
//
//  Created by Abhi Gaddipati on 12/1/25.
//

import SwiftUI

struct VerificationView: View {
    @ObservedObject var viewModel: AuthViewModel
    
    var body: some View {
        VStack(spacing: 32) {
            // Header
            VStack(spacing: 16) {
                Image(systemName: "message.fill")
                    .font(.system(size: 60))
                    .foregroundStyle(.blue)
                
                Text("Enter Verification Code")
                    .font(.title)
                    .fontWeight(.bold)
                
                Text("We sent a code to \(viewModel.phoneNumber)")
                    .font(.subheadline)
                    .foregroundStyle(.secondary)
            }
            .padding(.top, 60)
            
            // Code input
            VStack(alignment: .leading, spacing: 8) {
                Text("Verification Code")
                    .font(.headline)
                
                TextField("000000", text: $viewModel.verificationCode)
                    .keyboardType(.numberPad)
                    .textContentType(.oneTimeCode)
                    .padding()
                    .background(Color(.systemGray6))
                    .cornerRadius(12)
                    .multilineTextAlignment(.center)
                    .font(.title2)
                    .fontWeight(.semibold)
            }
            .padding(.horizontal)
            
            // Error message
            if let error = viewModel.errorMessage {
                Text(error)
                    .font(.caption)
                    .foregroundStyle(.red)
                    .padding(.horizontal)
            }
            
            // Verify button
            Button(action: {
                Task {
                    await viewModel.verifyCode()
                }
            }) {
                HStack {
                    if viewModel.isLoading {
                        ProgressView()
                            .progressViewStyle(.circular)
                            .scaleEffect(0.8)
                    }
                    Text(viewModel.isLoading ? "Verifying..." : "Verify")
                        .fontWeight(.semibold)
                }
                .frame(maxWidth: .infinity)
                .padding()
                .background(
                    LinearGradient(
                        colors: viewModel.verificationCode.isEmpty ? [.gray, .gray] : [.purple, .blue],
                        startPoint: .leading,
                        endPoint: .trailing
                    )
                )
                .foregroundStyle(.white)
                .cornerRadius(16)
            }
            .disabled(viewModel.verificationCode.isEmpty || viewModel.isLoading)
            .padding(.horizontal)
            
            // Resend code
            Button("Resend Code") {
                Task {
                    await viewModel.sendVerificationCode()
                }
            }
            .font(.subheadline)
            .foregroundStyle(.blue)
            
            Spacer()
        }
    }
}

