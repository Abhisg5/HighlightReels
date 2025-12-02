//
//  SearchView.swift
//  HighlightReels
//
//  Created by Abhi Gaddipati on 12/1/25.
//

import SwiftUI

struct SearchView: View {
    @EnvironmentObject var authViewModel: AuthViewModel
    @State private var searchText = ""
    @State private var viewModel: SearchViewModel?
    
    var body: some View {
        NavigationStack {
            VStack {
                // Search bar
                HStack {
                    Image(systemName: "magnifyingglass")
                        .foregroundStyle(.secondary)
                    TextField("Search users...", text: $searchText)
                        .onSubmit {
                            Task {
                                await viewModel?.searchUsers(query: searchText)
                            }
                        }
                        .onChange(of: searchText) { oldValue, newValue in
                            if newValue.isEmpty {
                                viewModel?.searchResults = []
                            } else {
                                Task {
                                    await viewModel?.searchUsers(query: newValue)
                                }
                            }
                        }
                }
                .padding()
                .background(Color(.systemGray6))
                .cornerRadius(12)
                .padding(.horizontal)
                
                // Search results
                if let viewModel = viewModel {
                    if viewModel.isLoading {
                        ProgressView()
                            .padding()
                    } else if searchText.isEmpty {
                        VStack(spacing: 16) {
                            Image(systemName: "person.2.fill")
                                .font(.system(size: 60))
                                .foregroundStyle(.secondary)
                            Text("Search for users to follow")
                                .font(.headline)
                                .foregroundStyle(.secondary)
                        }
                        .frame(maxWidth: .infinity, maxHeight: .infinity)
                    } else if viewModel.searchResults.isEmpty {
                        VStack(spacing: 16) {
                            Image(systemName: "person.slash")
                                .font(.system(size: 60))
                                .foregroundStyle(.secondary)
                            Text("No users found")
                                .font(.headline)
                                .foregroundStyle(.secondary)
                        }
                        .frame(maxWidth: .infinity, maxHeight: .infinity)
                    } else {
                        List(viewModel.searchResults) { user in
                            UserSearchRow(user: user, viewModel: viewModel)
                        }
                        .listStyle(.plain)
                    }
                } else {
                    VStack(spacing: 16) {
                        Image(systemName: "person.2.fill")
                            .font(.system(size: 60))
                            .foregroundStyle(.secondary)
                        Text("Search for users to follow")
                            .font(.headline)
                            .foregroundStyle(.secondary)
                    }
                    .frame(maxWidth: .infinity, maxHeight: .infinity)
                }
                
                Spacer()
            }
            .navigationTitle("Search")
            .onAppear {
                if let userId = authViewModel.currentUser?.id, viewModel == nil {
                    viewModel = SearchViewModel(currentUserId: userId)
                }
            }
            .onChange(of: authViewModel.currentUser?.id) { oldValue, newValue in
                if let userId = newValue, viewModel == nil {
                    viewModel = SearchViewModel(currentUserId: userId)
                }
            }
        }
    }
}

struct UserSearchRow: View {
    let user: User
    @ObservedObject var viewModel: SearchViewModel
    @State private var isFollowing = false
    @State private var isLoading = false
    
    var body: some View {
        HStack {
            Image(systemName: "person.circle.fill")
                .font(.title)
                .foregroundStyle(.purple)
            
            VStack(alignment: .leading, spacing: 4) {
                Text(user.displayName)
                    .font(.headline)
                Text(user.phoneNumber)
                    .font(.caption)
                    .foregroundStyle(.secondary)
            }
            
            Spacer()
            
            Button(action: {
                guard !isLoading else { return }
                isLoading = true
                Task {
                    if isFollowing {
                        await viewModel.unfollowUser(user)
                    } else {
                        await viewModel.followUser(user)
                    }
                    isFollowing.toggle()
                    isLoading = false
                }
            }) {
                if isLoading {
                    ProgressView()
                        .scaleEffect(0.8)
                        .padding(.horizontal, 16)
                        .padding(.vertical, 8)
                } else {
                    Text(isFollowing ? "Following" : "Follow")
                        .font(.subheadline)
                        .fontWeight(.semibold)
                        .padding(.horizontal, 16)
                        .padding(.vertical, 8)
                        .background(isFollowing ? Color.gray : Color.blue)
                        .foregroundStyle(.white)
                        .cornerRadius(8)
                }
            }
            .disabled(isLoading)
        }
        .padding(.vertical, 4)
    }
}

