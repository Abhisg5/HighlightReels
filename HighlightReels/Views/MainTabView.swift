//
//  MainTabView.swift
//  HighlightReels
//
//  Created by Abhi Gaddipati on 12/1/25.
//

import SwiftUI

struct MainTabView: View {
    @ObservedObject var authViewModel: AuthViewModel
    @StateObject private var permissionsService = PermissionsService()
    
    var body: some View {
        TabView {
            HomeFeedView()
                .environmentObject(authViewModel)
                .tabItem {
                    Label("Home", systemImage: "house.fill")
                }
            
            SearchView()
                .environmentObject(authViewModel)
                .tabItem {
                    Label("Search", systemImage: "magnifyingglass")
                }
            
            ProfileView(authViewModel: authViewModel)
                .tabItem {
                    Label("Profile", systemImage: "person.fill")
                }
            
            SettingsView(authViewModel: authViewModel, permissionsService: permissionsService)
                .tabItem {
                    Label("Settings", systemImage: "gearshape.fill")
                }
        }
        .environmentObject(permissionsService)
    }
}

