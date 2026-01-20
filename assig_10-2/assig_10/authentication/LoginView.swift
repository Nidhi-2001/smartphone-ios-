// LoginView.swift
import SwiftUI
import CoreData

struct LoginView: View {
    @State private var password = ""
    @State private var showError = false
    
    var onAdminLogin: () -> Void
    var onDoctorLogin: (Doctor) -> Void   // ← Now passes the actual Doctor object
    var onPatientLogin: (Patient) -> Void
    
    @Environment(\.managedObjectContext) private var context
    
    // Fetch all doctors once for quick lookup
    @FetchRequest(
        
        sortDescriptors: [NSSortDescriptor(keyPath: \Doctor.name, ascending: true)]
    ) private var allDoctors: FetchedResults<Doctor>
    
    @FetchRequest(
        
        sortDescriptors: [NSSortDescriptor(keyPath: \Patient.name, ascending: true)]
    ) private var allPatients: FetchedResults<Patient>
    
    var body: some View {
        VStack(spacing: 30) {
            Text("TeleMed Admin")
                .font(.largeTitle.bold())
            
            VStack(spacing: 20) {
                SecureField("Enter password", text: $password)
                    .textFieldStyle(.roundedBorder)
                    .padding(.horizontal, 40)
                    .autocapitalization(.none)
                
                Button("Login") {
                    handleUserLogin()
                }
                .buttonStyle(.borderedProminent)
            }
            
            Spacer()
        }
        .alert("Wrong Password", isPresented: $showError) {
            Button("OK") { password = "" }
        }
    }
    
    // In LoginView.swift — replace the entire function
    private func handleUserLogin() {
        let input = password.lowercased().trimmingCharacters(in: .whitespaces)
        
        // Admin
        if input == "demo123" {
            onAdminLogin()
            return
        }
        
        // Doctor login: doctor1, doctor2, doctor123
        if input.hasPrefix("doctor") {
            let numberPart = String(input.dropFirst(6)).trimmingCharacters(in: .whitespacesAndNewlines)
            if input == "doctor123" && !allDoctors.isEmpty {
                onDoctorLogin(allDoctors[0])
                return
            }
            if let number = Int(numberPart), number > 0, number <= allDoctors.count {
                onDoctorLogin(allDoctors[number - 1])
                return
            }
        }
        
        // Patient login: patient1, patient2, etc.
        if input.hasPrefix("patient") {
            let numberPart = String(input.dropFirst(7)).trimmingCharacters(in: .whitespacesAndNewlines)
            if let number = Int(numberPart), number > 0 {
                let index = number - 1
                if index < allPatients.count {
                    onPatientLogin(allPatients[index])
                    return
                }
            }
        }
        
        showError = true
    }
}
