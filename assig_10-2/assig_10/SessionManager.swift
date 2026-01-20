//
//  SessionManager.swift
//  assig_10
//

import Foundation
import CoreData
import Combine

class SessionManager: ObservableObject {
    static let shared = SessionManager()
    
    private let roleKey = "LoggedInRole"
    private let userIDKey = "LoggedInUserID"
    
    @Published var currentRole: String? = nil
    @Published var currentUserID: Int64 = 0
    
    private init() {
        // Restore session from UserDefaults
        if let role = UserDefaults.standard.string(forKey: roleKey) {
            currentRole = role
            currentUserID = Int64(UserDefaults.standard.integer(forKey: userIDKey))
        }
    }
    
    func login(role: String, userID: Int64) {
        currentRole = role
        currentUserID = userID
        UserDefaults.standard.set(role, forKey: roleKey)
        UserDefaults.standard.set(userID, forKey: userIDKey)
    }
    
    func logout() {
        currentRole = nil
        currentUserID = 0
        UserDefaults.standard.removeObject(forKey: roleKey)
        UserDefaults.standard.removeObject(forKey: userIDKey)
    }
    
    // MARK: - Helper Fetch Methods
    func fetchLoggedInDoctor(context: NSManagedObjectContext) -> Doctor? {
        guard currentRole == "doctor" else { return nil }
        let request = Doctor.fetchRequest()
        request.predicate = NSPredicate(format: "id == %lld", currentUserID)
        return try? context.fetch(request).first
    }
    
    func fetchLoggedInPatient(context: NSManagedObjectContext) -> Patient? {
        guard currentRole == "patient" else { return nil }
        let request = Patient.fetchRequest()
        request.predicate = NSPredicate(format: "id == %lld", currentUserID)
        return try? context.fetch(request).first
    }
}
