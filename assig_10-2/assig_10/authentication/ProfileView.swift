//
//  ProfileView.swift
//  assig_10
//
//  Created by Nidhi on 12/7/25.
//


// File: ProfileView.swift
import SwiftUI

struct ProfileView: View {
    @Environment(\.colorScheme) var colorScheme
    @State private var showingLogoutAlert = false
    
    // This closure will be called when the user logs out
    var onLogout: () -> Void
    
    var body: some View {
        NavigationView {
            Form {
                // MARK: - User Info Section
                Section(header: Text("Account")) {
                    HStack {
                        Image(systemName: "person.crop.circle.fill")
                            .font(.system(size: 60))
                            .foregroundColor(.black)
                            .padding(.trailing, 8)
                        
                        VStack(alignment: .leading, spacing: 4) {
                            Text("Telemedicine Admin")
                                .font(.title2)
                                .fontWeight(.semibold)
                            Text("Demo Account")
                                .font(.subheadline)
                                .foregroundColor(.secondary)
                        }
                    }
                    .padding(.vertical, 8)
                }
                
                // MARK: - App Info Section
                Section(header: Text("App Info")) {
                    Label("Version 1.0 (Demo)", systemImage: "info.circle")
                    Label("Built with SwiftUI & Core Data", systemImage: "hammer.fill")
                }
                
                // MARK: - Logout Section
                Section {
                    Button(action: {
                        showingLogoutAlert = true
                    }) {
                        HStack {
                            Spacer()
                            Text("Logout")
                                .fontWeight(.semibold)
                                .foregroundColor(.red)
                            Spacer()
                        }
                    }
                }
            }
            .navigationTitle("Profile")
            .navigationBarTitleDisplayMode(.inline)
            .alert("Logout", isPresented: $showingLogoutAlert) {
                Button("Cancel", role: .cancel) { }
                Button("Logout", role: .destructive) {
                    onLogout()
                }
            } message: {
                Text("Are you sure you want to log out?")
            }
        }
    }
}

// MARK: - Preview
struct ProfileView_Previews: PreviewProvider {
    static var previews: some View {
        ProfileView {
            print("Logged out!")
        }
    }
}
