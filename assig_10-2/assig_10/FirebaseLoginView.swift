//
//  FirebaseLoginView.swift
//  assig_10
//
//  Created by Nidhi on 12/13/25.
//


//
//  FirebaseLoginView.swift
//  assig_10
//
//  Modern Firebase Authentication UI
//

import SwiftUI

struct FirebaseLoginView: View {
    @StateObject private var authManager = AuthenticationManager()
    @Environment(\.managedObjectContext) private var context
    
    @State private var email = ""
    @State private var password = ""
    @State private var showingSignUp = false
    @State private var showingForgotPassword = false
    @State private var showError = false
    
    var body: some View {
        NavigationStack {
            ZStack {
                // Background gradient
                LinearGradient(
                    colors: [Color.blue.opacity(0.6), Color.purple.opacity(0.6)],
                    startPoint: .topLeading,
                    endPoint: .bottomTrailing
                )
                .ignoresSafeArea()
                
                ScrollView {
                    VStack(spacing: 30) {
                        Spacer(minLength: 40)
                        
                        // Logo and Title
                        VStack(spacing: 16) {
                            Image(systemName: "cross.case.circle.fill")
                                .font(.system(size: 80))
                                .foregroundColor(.white)
                                .shadow(radius: 10)
                            
                            Text("TeleMed")
                                .font(.system(size: 48, weight: .bold))
                                .foregroundColor(.white)
                            
                            Text("Healthcare Management System")
                                .font(.subheadline)
                                .foregroundColor(.white.opacity(0.9))
                        }
                        .padding(.bottom, 20)
                        
                        // Login Form
                        VStack(spacing: 20) {
                            // Email Field
                            HStack {
                                Image(systemName: "envelope.fill")
                                    .foregroundColor(.blue)
                                    .frame(width: 24)
                                
                                TextField("Email", text: $email)
                                    .textContentType(.emailAddress)
                                    .autocapitalization(.none)
                                    .keyboardType(.emailAddress)
                            }
                            .padding()
                            .background(Color.white)
                            .cornerRadius(12)
                            .shadow(color: .black.opacity(0.1), radius: 5)
                            
                            // Password Field
                            HStack {
                                Image(systemName: "lock.fill")
                                    .foregroundColor(.blue)
                                    .frame(width: 24)
                                
                                SecureField("Password", text: $password)
                                    .textContentType(.password)
                            }
                            .padding()
                            .background(Color.white)
                            .cornerRadius(12)
                            .shadow(color: .black.opacity(0.1), radius: 5)
                            
                            // Forgot Password
                            Button {
                                showingForgotPassword = true
                            } label: {
                                Text("Forgot Password?")
                                    .font(.subheadline)
                                    .foregroundColor(.white)
                            }
                            .frame(maxWidth: .infinity, alignment: .trailing)
                            
                            // Login Button
                            Button {
                                Task {
                                    await signIn()
                                }
                            } label: {
                                HStack {
                                    if authManager.isLoading {
                                        ProgressView()
                                            .progressViewStyle(.circular)
                                            .tint(.white)
                                    } else {
                                        Text("Login")
                                            .font(.headline)
                                        Image(systemName: "arrow.right.circle.fill")
                                    }
                                }
                                .foregroundColor(.white)
                                .frame(maxWidth: .infinity)
                                .padding()
                                .background(Color.blue)
                                .cornerRadius(12)
                                .shadow(color: .black.opacity(0.2), radius: 10)
                            }
                            .disabled(authManager.isLoading || email.isEmpty || password.isEmpty)
                            
                            // Sign Up Link
                            Button {
                                showingSignUp = true
                            } label: {
                                HStack(spacing: 4) {
                                    Text("Don't have an account?")
                                        .foregroundColor(.white.opacity(0.9))
                                    Text("Sign Up")
                                        .foregroundColor(.white)
                                        .fontWeight(.semibold)
                                }
                                .font(.subheadline)
                            }
                            .padding(.top, 8)
                        }
                        .padding(.horizontal, 30)
                        
                        Spacer(minLength: 40)
                        
                        // Demo Credentials
                        VStack(spacing: 8) {
                            Text("Demo Login Credentials:")
                                .font(.caption)
                                .foregroundColor(.white.opacity(0.8))
                            
                            Text("Admin: admin@telemed.com / admin123")
                                .font(.caption2)
                                .foregroundColor(.white.opacity(0.7))
                        }
                    }
                }
            }
            .sheet(isPresented: $showingSignUp) {
                FirebaseSignUpView()
                    .environmentObject(authManager)
            }
            .sheet(isPresented: $showingForgotPassword) {
                ForgotPasswordView()
                    .environmentObject(authManager)
            }
            .alert("Login Error", isPresented: $showError) {
                Button("OK") {
                    authManager.errorMessage = nil
                }
            } message: {
                Text(authManager.errorMessage ?? "Unknown error")
            }
            .onChange(of: authManager.errorMessage) { _, newValue in
                if newValue != nil {
                    showError = true
                }
            }
            .onChange(of: authManager.isAuthenticated) { _, isAuth in
                if isAuth {
                    Task {
                        try? await authManager.syncWithCoreData(context: context)
                    }
                }
            }
        }
    }
    
    // MARK: - Sign In Function (UPDATED)
    private func signIn() async {
        do {
            print("🔵 Attempting sign in...")
            try await authManager.signIn(email: email, password: password)
            print("✅ Sign in successful")
            
            // Give it a moment to load role
            try? await Task.sleep(nanoseconds: 500_000_000) // 0.5 seconds
            
            if authManager.userRole != nil {
                print("✅ User role loaded: \(authManager.userRole?.rawValue ?? "nil")")
            } else {
                print("⚠️ User role not loaded yet")
            }
            
        } catch {
            print("❌ Sign in error: \(error)")
            // Error handled by authManager
        }
    }
}

// MARK: - Forgot Password View
struct ForgotPasswordView: View {
    @EnvironmentObject var authManager: AuthenticationManager
    @Environment(\.dismiss) private var dismiss
    
    @State private var email = ""
    @State private var showSuccess = false
    @State private var showError = false
    @State private var isLoading = false
    
    var body: some View {
        NavigationStack {
            ZStack {
                // Background gradient matching login screen
                LinearGradient(
                    colors: [Color.blue.opacity(0.6), Color.purple.opacity(0.6)],
                    startPoint: .topLeading,
                    endPoint: .bottomTrailing
                )
                .ignoresSafeArea()
                
                VStack(spacing: 24) {
                    Spacer()
                    
                    // Icon
                    Image(systemName: "lock.rotation")
                        .font(.system(size: 80))
                        .foregroundColor(.white)
                        .padding(.bottom, 20)
                    
                    // Title
                    Text("Reset Password")
                        .font(.largeTitle.bold())
                        .foregroundColor(.white)
                    
                    Text("Enter your email to receive a password reset link")
                        .font(.subheadline)
                        .foregroundColor(.white.opacity(0.9))
                        .multilineTextAlignment(.center)
                        .padding(.horizontal, 40)
                    
                    // Email Field
                    HStack {
                        Image(systemName: "envelope.fill")
                            .foregroundColor(.white)
                            .frame(width: 24)
                        
                        TextField("Email", text: $email)
                            .foregroundColor(.white)
                            .autocapitalization(.none)
                            .keyboardType(.emailAddress)
                            .textContentType(.emailAddress)
                    }
                    .padding()
                    .background(Color.white.opacity(0.2))
                    .cornerRadius(12)
                    .padding(.horizontal, 30)
                    
                    // Send Button
                    Button {
                        Task { await resetPassword() }
                    } label: {
                        HStack {
                            if isLoading {
                                ProgressView()
                                    .progressViewStyle(.circular)
                                    .tint(.white)
                            } else {
                                Text("Send Reset Link")
                                    .font(.headline)
                                Image(systemName: "paperplane.fill")
                            }
                        }
                        .foregroundColor(.white)
                        .frame(maxWidth: .infinity)
                        .padding()
                        .background(email.isEmpty ? Color.gray : Color.blue)
                        .cornerRadius(12)
                        .shadow(color: .black.opacity(0.2), radius: 10)
                    }
                    .disabled(email.isEmpty || isLoading)
                    .padding(.horizontal, 30)
                    
                    Spacer()
                }
            }
            .navigationTitle("Forgot Password")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button {
                        dismiss()
                    } label: {
                        HStack(spacing: 4) {
                            Image(systemName: "xmark.circle.fill")
                            Text("Cancel")
                        }
                        .foregroundColor(.white)
                    }
                }
            }
            .alert("Success", isPresented: $showSuccess) {
                Button("OK") {
                    dismiss()
                }
            } message: {
                Text("Password reset link sent to \(email). Please check your inbox.")
            }
            .alert("Error", isPresented: $showError) {
                Button("OK") { }
            } message: {
                Text(authManager.errorMessage ?? "Failed to send reset link. Please try again.")
            }
        }
    }
    
    // MARK: - Reset Password Function
    private func resetPassword() async {
        guard !email.isEmpty else { return }
        
        isLoading = true
        defer { isLoading = false }
        
        do {
            try await authManager.resetPassword(email: email)
            
            // Success feedback
            await MainActor.run {
                let generator = UINotificationFeedbackGenerator()
                generator.notificationOccurred(.success)
                showSuccess = true
            }
        } catch {
            await MainActor.run {
                showError = true
            }
        }
    }
}

// MARK: - Preview
struct ForgotPasswordView_Previews: PreviewProvider {
    static var previews: some View {
        ForgotPasswordView()
            .environmentObject(AuthenticationManager())
    }
}
