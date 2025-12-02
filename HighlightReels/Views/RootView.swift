//
//  RootView.swift
//  HighlightReels
//
//  Created by Abhi Gaddipati on 12/1/25.
//

import SwiftUI

struct RootView: View {
    @EnvironmentObject var authViewModel: AuthViewModel
    
    var body: some View {
        Group {
            switch authViewModel.authState {
            case .unauthenticated, .phoneNumberEntered:
                LoginView(viewModel: authViewModel)
            case .verificationCodeSent:
                VerificationView(viewModel: authViewModel)
            case .verified, .profileSetupRequired:
                ProfileSetupView(viewModel: authViewModel)
            case .authenticated:
                MainTabView(authViewModel: authViewModel)
            }
        }
        .onAppear {
            authViewModel.checkAuthState()
        }
    }
}

