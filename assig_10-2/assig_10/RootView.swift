//
//  RootView.swift
//  assig_10
//

import SwiftUI
import CoreData
import FirebaseAuth

struct RootView: View {
    @StateObject private var authManager = AuthenticationManager()
    @Environment(\.managedObjectContext) private var context
    
    var body: some View {
        Group {
            if authManager.isAuthenticated {
                if let role = authManager.userRole {
                    
                    
                    switch role {
                    case .admin:
                        MainTabView(onLogout: handleLogout)
                    case .doctor:
                        DoctorRootView(authManager: authManager, onLogout: handleLogout)
                    case .patient:
                        PatientRootView(authManager: authManager, onLogout: handleLogout)
                    }
                } else {
                    LoadingView(message: "Loading profile...")
                }
            } else {
                FirebaseLoginView()
                    .environmentObject(authManager)
            }
        }
        .animation(.easeInOut, value: authManager.isAuthenticated)
        .animation(.easeInOut, value: authManager.userRole)
    }
    
    private func handleLogout() {
        do {
            try authManager.signOut()
        } catch {
            print("❌ Logout error: \(error)")
        }
    }
}

// MARK: - Doctor Root View
struct DoctorRootView: View {
    @ObservedObject var authManager: AuthenticationManager
    let onLogout: () -> Void
    
    @Environment(\.managedObjectContext) private var context
    @State private var doctor: Doctor?
    @State private var isLoading = true
    
    var body: some View {
        Group {
            if isLoading {
                LoadingView(message: "Loading doctor profile...")
            } else if let doctor = doctor {
                DoctorDashboardView(loggedInDoctor: doctor, onLogout: onLogout)
                    .environmentObject(authManager)
            } else {
                ErrorView(message: "Doctor profile not found")
            }
        }
        .task {
            await loadDoctor()
        }
    }
    
    private func loadDoctor() async {
        guard let uid = authManager.user?.uid else {
            isLoading = false
            return
        }
        
        print("🔵 Loading doctor profile for UID: \(uid)")
        
        // Try to find doctor in Core Data
        let request = Doctor.fetchRequest()
        request.predicate = NSPredicate(format: "firebaseUID == %@", uid)
        
        if let existingDoctor = try? context.fetch(request).first {
            await MainActor.run {
                self.doctor = existingDoctor
                self.isLoading = false
            }
            return
        }
        
        // Not found - sync from Firebase
        print("⚠️ No doctor found in Core Data, attempting sync...")
        
        do {
            try await authManager.syncWithCoreData(context: context)
            
            // Try again
            if let syncedDoctor = try? context.fetch(request).first {
                await MainActor.run {
                    self.doctor = syncedDoctor
                    self.isLoading = false
                }
            } else {
                await MainActor.run {
                    self.isLoading = false
                }
            }
        } catch {
            print("❌ Error syncing doctor: \(error)")
            await MainActor.run {
                self.isLoading = false
            }
        }
    }
}

// MARK: - Patient Root View
struct PatientRootView: View {
    @ObservedObject var authManager: AuthenticationManager
    let onLogout: () -> Void
    
    @Environment(\.managedObjectContext) private var context
    @State private var patient: Patient?
    @State private var isLoading = true
    
    var body: some View {
        Group {
            if isLoading {
                LoadingView(message: "Loading patient profile...")
            } else if let patient = patient {
                PatientDashboardView(patient: patient, onLogout: onLogout)
            } else {
                ErrorView(message: "Patient profile not found")
            }
        }
        .task {
            await loadPatient()
        }
    }
    
    private func loadPatient() async {
        guard let uid = authManager.user?.uid else {
            isLoading = false
            return
        }
        
        let request = Patient.fetchRequest()
        request.predicate = NSPredicate(format: "firebaseUID == %@", uid)
        
        if let existingPatient = try? context.fetch(request).first {
            await MainActor.run {
                self.patient = existingPatient
                self.isLoading = false
            }
            return
        }
        
        do {
            try await authManager.syncWithCoreData(context: context)
            
            if let syncedPatient = try? context.fetch(request).first {
                await MainActor.run {
                    self.patient = syncedPatient
                    self.isLoading = false
                }
            } else {
                await MainActor.run {
                    self.isLoading = false
                }
            }
        } catch {
            await MainActor.run {
                self.isLoading = false
            }
        }
    }
}

// MARK: - Helper Views
struct LoadingView: View {
    let message: String
    
    var body: some View {
        VStack(spacing: 20) {
            ProgressView()
                .scaleEffect(1.5)
            Text(message)
                .foregroundColor(.secondary)
        }
    }
}

struct ErrorView: View {
    let message: String
    
    var body: some View {
        VStack(spacing: 20) {
            Image(systemName: "exclamationmark.triangle.fill")
                .font(.system(size: 60))
                .foregroundColor(.orange)
            Text(message)
                .font(.headline)
                .foregroundColor(.secondary)
        }
        .padding()
    }
}
