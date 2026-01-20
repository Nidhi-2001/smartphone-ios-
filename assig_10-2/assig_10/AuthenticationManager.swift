//
//  AuthenticationManager.swift
//  assig_10
//
//  Firebase Authentication Manager
//

import Foundation
import SwiftUI
import FirebaseAuth
import FirebaseFirestore
import CoreData
import Combine

enum UserRole: String, Codable {
    case admin
    case doctor
    case patient
}

@MainActor
class AuthenticationManager: ObservableObject {
    @Published var user: User?
    @Published var isAuthenticated = false
    @Published var userRole: UserRole?
    @Published var isLoading = false
    @Published var errorMessage: String?
    
    let db = Firestore.firestore()
    private var authStateHandler: AuthStateDidChangeListenerHandle?
    
    init() {
        registerAuthStateHandler()
    }
    
    // MARK: - Auth State Listener
    private func registerAuthStateHandler() {
        authStateHandler = Auth.auth().addStateDidChangeListener { [weak self] _, user in
            guard let self = self else { return }
            
            Task { @MainActor in
                self.user = user
                self.isAuthenticated = user != nil
                
                if user != nil {
                    print("✅ User authenticated: \(user?.uid ?? "unknown")")
                    await self.loadUserRole()
                } else {
                    print("ℹ️ User signed out")
                    self.userRole = nil
                }
            }
        }
    }
    
    // MARK: - Load User Role
    func loadUserRole() async {
        guard let uid = user?.uid else {
            userRole = nil
            return
        }
        
        print("🔵 Loading user role for UID: \(uid)")
        
        do {
            let snapshot = try await db.collection("users").document(uid).getDocument()
            
            if let data = snapshot.data() {
                print("🔵 Firestore document data: \(data)")
                
                if let roleString = data["role"] as? String,
                   let role = UserRole(rawValue: roleString) {
                    userRole = role
                    print("✅ Loaded role from Firestore: \(roleString)")
                } else {
                    print("⚠️ No role field found in document")
                    userRole = nil
                }
            } else {
                print("⚠️ No Firestore document found for UID: \(uid)")
                userRole = nil
            }
        } catch {
            print("❌ Error loading user role: \(error)")
            userRole = nil
        }
    }
    
    // MARK: - Sign In
    func signIn(email: String, password: String) async throws {
        isLoading = true
        errorMessage = nil
        
        do {
            let result = try await Auth.auth().signIn(withEmail: email, password: password)
            user = result.user
            isAuthenticated = true
            
            // Load role
            await loadUserRole()
            
            isLoading = false
        } catch {
            isLoading = false
            errorMessage = error.localizedDescription
            throw error
        }
    }
    
    // MARK: - Sign Up
    func signUp(email: String, password: String, name: String, role: UserRole, departmentID: Int? = nil, specialization: String? = nil) async throws {
        isLoading = true
        errorMessage = nil
        
        do {
            // Create auth user
            let result = try await Auth.auth().createUser(withEmail: email, password: password)
            let uid = result.user.uid
            
            // Prepare user data
            var userData: [String: Any] = [
                "email": email,
                "name": name,
                "role": role.rawValue,
                "createdAt": Date().timeIntervalSince1970
            ]
            
            if role == .doctor {
                if let dept = departmentID {
                    userData["departmentID"] = dept
                }
                if let spec = specialization {
                    userData["specialization"] = spec
                }
            }
            
            // Save to Firestore
            try await db.collection("users").document(uid).setData(userData)
            
            print("✅ Role saved to Firestore")
            
            // Set role locally
            userRole = role
            print("✅ UserRole set locally: \(role.rawValue)")
            
            user = result.user
            isAuthenticated = true
            isLoading = false
            
        } catch {
            isLoading = false
            errorMessage = error.localizedDescription
            throw error
        }
    }
    
    // MARK: - Sign Out
    func signOut() throws {
        try Auth.auth().signOut()
        user = nil
        isAuthenticated = false
        userRole = nil
        
        print("🔵 User logged out, clearing local data")
    }
    
    // MARK: - Reset Password
    func resetPassword(email: String) async throws {
        try await Auth.auth().sendPasswordReset(withEmail: email)
    }
    
    // MARK: - Sync with Core Data (FIXED - Use shared persistence)
    func syncWithCoreData(context: NSManagedObjectContext) async throws {
        guard let uid = user?.uid,
              let role = userRole else {
            print("⚠️ Missing UID or role for sync")
            return
        }
        
        // Fetch Firestore data
        let snapshot = try await db.collection("users").document(uid).getDocument()
        
        guard let data = snapshot.data() else {
            print("⚠️ No Firestore data to sync")
            return
        }
        
        print("🔵 Syncing Core Data with Firestore data:")
        print("   - UID: \(uid)")
        print("   - Data: \(data)")
        
        await MainActor.run {
            switch role {
            case .doctor:
                syncDoctor(uid: uid, data: data, context: context)
            case .patient:
                syncPatient(uid: uid, data: data, context: context)
            case .admin:
                break
            }
        }
    }
    
    // MARK: - Sync Doctor
    private func syncDoctor(uid: String, data: [String: Any], context: NSManagedObjectContext) {
        let request = Doctor.fetchRequest()
        request.predicate = NSPredicate(format: "firebaseUID == %@", uid)
        
        let doctor: Doctor
        if let existing = try? context.fetch(request).first {
            print("✅ Found existing doctor in Core Data")
            doctor = existing
        } else {
            print("🔵 Creating new doctor in Core Data")
            doctor = Doctor(context: context)
            doctor.firebaseUID = uid
            
            // Auto-increment ID
            let allDoctors = try? context.fetch(Doctor.fetchRequest())
            let maxID = allDoctors?.compactMap { $0.id }.max() ?? 0
            doctor.id = maxID + 1
        }
        
        // Update fields
        if let name = data["name"] as? String {
            doctor.name = name
            print("✅ Set doctor name: \(name)")
        }
        
        if let spec = data["specialization"] as? String {
            doctor.specialization = spec
            print("✅ Set specialization: \(spec)")
        }
        
        if let deptID = data["departmentID"] as? Int {
            let deptRequest = Department.fetchRequest()
            deptRequest.predicate = NSPredicate(format: "id == %d", deptID)
            if let dept = try? context.fetch(deptRequest).first {
                doctor.departments = dept
                print("✅ Linked to department: \(dept.name ?? "unknown")")
            }
        }
        
        doctor.is_available = true
        
        // Save
        do {
            try context.save()
            print("✅ Core Data saved successfully")
        } catch {
            print("❌ Error saving Core Data: \(error)")
        }
        
        print("✅ Sync completed")
    }
    
    // MARK: - Sync Patient
    private func syncPatient(uid: String, data: [String: Any], context: NSManagedObjectContext) {
        let request = Patient.fetchRequest()
        request.predicate = NSPredicate(format: "firebaseUID == %@", uid)
        
        let patient: Patient
        if let existing = try? context.fetch(request).first {
            patient = existing
        } else {
            patient = Patient(context: context)
            patient.firebaseUID = uid
            
            let allPatients = try? context.fetch(Patient.fetchRequest())
            let maxID = allPatients?.compactMap { $0.id }.max() ?? 0
            patient.id = maxID + 1
        }
        
        if let name = data["name"] as? String {
            patient.name = name
        }
        
        if let age = data["age"] as? Int {
            patient.age = Int16(age)
        }
        
        if let phone = data["phone"] as? String {
            patient.phone = phone
        }
        
        patient.admission_date = Date()
        patient.bed_number = Int16.random(in: 100...999)
        
        do {
            try context.save()
        } catch {
            print("❌ Error saving patient: \(error)")
        }
    }
    
    deinit {
        if let handler = authStateHandler {
            Auth.auth().removeStateDidChangeListener(handler)
        }
    }
}
