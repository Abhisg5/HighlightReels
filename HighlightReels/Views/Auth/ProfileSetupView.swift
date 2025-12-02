//
//  ProfileSetupView.swift
//  HighlightReels
//
//  Created by Abhi Gaddipati on 12/1/25.
//

import SwiftUI

struct ProfileSetupView: View {
    @ObservedObject var viewModel: AuthViewModel
    
    var body: some View {
        VStack(spacing: 32) {
            // Header
            VStack(spacing: 16) {
                Image(systemName: "person.circle.fill")
                    .font(.system(size: 60))
                    .foregroundStyle(.purple)
                
                Text("Complete Your Profile")
                    .font(.title)
                    .fontWeight(.bold)
                
                Text("Tell us a bit about yourself")
                    .font(.subheadline)
                    .foregroundStyle(.secondary)
            }
            .padding(.top, 60)
            
            // Name input
            VStack(alignment: .leading, spacing: 8) {
                Text("Display Name")
                    .font(.headline)
                
                TextField("Your name", text: $viewModel.displayName)
                    .textContentType(.name)
                    .padding()
                    .background(Color(.systemGray6))
                    .cornerRadius(12)
            }
            .padding(.horizontal)
            
            // Birthday picker
            VStack(alignment: .leading, spacing: 8) {
                Text("Birthday")
                    .font(.headline)
                
                DatePicker(
                    "Birthday",
                    selection: $viewModel.birthday,
                    displayedComponents: .date
                )
                .datePickerStyle(.compact)
                .padding()
                .background(Color(.systemGray6))
                .cornerRadius(12)
            }
            .padding(.horizontal)
            
            // Error message
            if let error = viewModel.errorMessage {
                Text(error)
                    .font(.caption)
                    .foregroundStyle(.red)
                    .padding(.horizontal)
            }
            
            // Complete button
            Button(action: {
                Task {
                    await viewModel.completeProfileSetup()
                }
            }) {
                HStack {
                    if viewModel.isLoading {
                        ProgressView()
                            .progressViewStyle(.circular)
                            .scaleEffect(0.8)
                    }
                    Text(viewModel.isLoading ? "Creating Profile..." : "Complete Setup")
                        .fontWeight(.semibold)
                }
                .frame(maxWidth: .infinity)
                .padding()
                .background(
                    LinearGradient(
                        colors: viewModel.displayName.isEmpty ? [.gray, .gray] : [.purple, .blue],
                        startPoint: .leading,
                        endPoint: .trailing
                    )
                )
                .foregroundStyle(.white)
                .cornerRadius(16)
            }
            .disabled(viewModel.displayName.isEmpty || viewModel.isLoading)
            .padding(.horizontal)
            
            Spacer()
        }
    }
}

