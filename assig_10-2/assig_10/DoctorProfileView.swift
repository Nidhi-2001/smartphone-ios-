//
//  DoctorProfileView.swift
//  assig_10
//

import SwiftUI
import CoreData
import FirebaseAuth
import FirebaseFirestore

struct DoctorProfileView: View {
    @ObservedObject var doctor: Doctor
    let onLogout: () -> Void
    
    @EnvironmentObject var authManager: AuthenticationManager
    @Environment(\.managedObjectContext) private var context
    
    @State private var showingLogoutAlert = false
    @State private var doctorName: String = ""
    @State private var isLoadingName = false
    
    // Computed properties for stats
    private var activePatients: Int {
        (doctor.patients?.allObjects as? [Patient])?.filter { $0.discharge_date == nil }.count ?? 0
    }
    
    private var dischargedPatients: Int {
        (doctor.patients?.allObjects as? [Patient])?.filter { $0.discharge_date != nil }.count ?? 0
    }
    
    private var totalPatients: Int {
        doctor.patients?.count ?? 0
    }
    
    var body: some View {
        NavigationStack {
            Form {
                // Doctor Info
                Section("Doctor Profile") {
                    HStack {
                        ZStack {
                            Circle()
                                .fill(LinearGradient(
                                    colors: [.blue, .purple],
                                    startPoint: .topLeading,
                                    endPoint: .bottomTrailing
                                ))
                                .frame(width: 80, height: 80)
                            
                            if isLoadingName {
                                ProgressView()
                                    .tint(.white)
                            } else {
                                Image(systemName: "stethoscope")
                                    .font(.system(size: 35))
                                    .foregroundColor(.white)
                            }
                        }
                        
                        VStack(alignment: .leading, spacing: 8) {
                            // Display name with fallbacks
                            Text("Dr. \(displayName)")
                                .font(.title2.bold())
                            
                            Text(doctor.specialization ?? "General Practice")
                                .font(.subheadline)
                                .foregroundColor(.secondary)
                            
                            // Firebase UID indicator
                            if doctor.firebaseUID != nil {
                                HStack(spacing: 4) {
                                    Image(systemName: "checkmark.seal.fill")
                                        .font(.caption)
                                        .foregroundColor(.green)
                                    Text("Verified Account")
                                        .font(.caption)
                                        .foregroundColor(.green)
                                }
                            }
                        }
                    }
                    .padding(.vertical, 8)
                }
                
                // Debug Section (Remove in production)
                Section("Debug Info") {
                    LabeledContent("Core Data Name", value: doctor.name ?? "nil")
                    LabeledContent("State Name", value: doctorName.isEmpty ? "empty" : doctorName)
                    LabeledContent("Firebase UID", value: doctor.firebaseUID ?? "nil")
                    LabeledContent("Doctor ID", value: "\(doctor.id)")
                }
                
                Section("Work Hours") {
                    NavigationLink("Set Availability") {
                        DoctorAvailabilityView(doctor: doctor)
                    }
                }
                
                // Stats
                Section("My Stats") {
                    Label("\(totalPatients) Total Patients", systemImage: "person.3")
                    Label("\(activePatients) Active Patients", systemImage: "bed.double.fill")
                        .foregroundColor(.orange)
                    Label("\(dischargedPatients) Discharged", systemImage: "checkmark.circle.fill")
                        .foregroundColor(.green)
                }
                
                // Department
                if let dept = doctor.departments {
                    Section("Department") {
                        Label("\(dept.name ?? "Unknown")", systemImage: "cross.case")
                        Label("\(dept.hospital?.name ?? "Hospital")", systemImage: "building.2")
                    }
                }
                
                // Logout
                Section {
                    Button("Logout") {
                        showingLogoutAlert = true
                    }
                    .foregroundColor(.red)
                    .frame(maxWidth: .infinity)
                }
            }
            .navigationTitle("My Profile")
            .alert("Logout", isPresented: $showingLogoutAlert) {
                Button("Cancel", role: .cancel) {}
                Button("Logout", role: .destructive) { onLogout() }
            } message: {
                Text("Are you sure you want to log out?")
            }
            .onAppear {
                print("ðŸ”µ DoctorProfileView appeared")
                print("   - Doctor name in Core Data: \(doctor.name ?? "nil")")
                print("   - Firebase UID: \(doctor.firebaseUID ?? "nil")")
                loadDoctorName()
            }
            .refreshable {
                await loadDoctorNameAsync()
            }
        }
    }
    
    // MARK: - Display Name with Fallbacks
    private var displayName: String {
        // Priority order:
        // 1. Core Data name
        // 2. State variable from Firestore
        // 3. Firebase displayName
        // 4. Truncated UID
        // 5. Default "Doctor"
        
        if let name = doctor.name, !name.isEmpty {
            print("âœ… Using Core Data name: \(name)")
            return name
        }
        
        if !doctorName.isEmpty {
            print("âœ… Using Firestore name: \(doctorName)")
            return doctorName
        }
        
        if let displayName = authManager.user?.displayName, !displayName.isEmpty {
            print("âœ… Using Firebase displayName: \(displayName)")
            return displayName
        }
        
        if let uid = doctor.firebaseUID {
            print("âš ï¸ Using truncated UID")
            return "Doctor (\(uid.prefix(6))...)"
        }
        
        print("âš ï¸ Using default 'Doctor'")
        return "Doctor"
    }
    
    // MARK: - Load Doctor Name from Firestore (Synchronous)
    private func loadDoctorName() {
        // If we already have a name in Core Data, we're good
        if let name = doctor.name, !name.isEmpty {
            doctorName = name
            print("âœ… Already have name in Core Data: \(name)")
            return
        }
        
        Task {
            await loadDoctorNameAsync()
        }
    }
    
    // MARK: - Load Doctor Name (Async)
    private func loadDoctorNameAsync() async {
        isLoadingName = true
        defer { isLoadingName = false }
        
        // Try multiple sources for UID
        guard let uid = doctor.firebaseUID ?? authManager.user?.uid else {
            print("âŒ No Firebase UID found for doctor")
            return
        }
        
        print("ðŸ”µ Loading name from Firestore for UID: \(uid)")
        
        do {
            let snapshot = try await authManager.db.collection("users").document(uid).getDocument()
            
            if let data = snapshot.data() {
                print("âœ… Firestore data retrieved: \(data)")
                
                if let name = data["name"] as? String {
                    await MainActor.run {
                        print("âœ… Loaded doctor name from Firestore: \(name)")
                        doctorName = name
                        
                        // Update Core Data if name is missing
                        if doctor.name == nil || doctor.name?.isEmpty == true {
                            doctor.name = name
                            do {
                                try context.save()
                                print("âœ… Updated doctor name in Core Data")
                            } catch {
                                print("âŒ Error saving to Core Data: \(error)")
                            }
                        }
                    }
                } else {
                    print("âš ï¸ No 'name' field in Firestore document")
                }
            } else {
                print("âš ï¸ No data in Firestore document for UID: \(uid)")
            }
        } catch {
            print("âŒ Error loading doctor name from Firestore: \(error)")
        }
    }
}
