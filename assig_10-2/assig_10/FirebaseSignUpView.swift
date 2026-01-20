//
//  FirebaseSignUpView.swift
//  assig_10
//
//  Enhanced with complete patient information collection
//

import SwiftUI
import CoreData
import FirebaseAuth
internal import FirebaseFirestoreInternal

struct FirebaseSignUpView: View {
    @EnvironmentObject var authManager: AuthenticationManager
    @Environment(\.dismiss) private var dismiss
    @Environment(\.managedObjectContext) private var context
    
    @State private var selectedRole: UserRole = .patient
    @State private var showError = false
    @State private var currentStep = 1
    
    var body: some View {
        NavigationStack {
            ZStack {
                LinearGradient(
                    colors: [Color.blue.opacity(0.6), Color.purple.opacity(0.6)],
                    startPoint: .topLeading,
                    endPoint: .bottomTrailing
                )
                .ignoresSafeArea()
                
                VStack(spacing: 0) {
                    // Progress Indicator
                    if selectedRole == .patient {
                        progressIndicator
                            .padding(.top, 20)
                    }
                    
                    ScrollView {
                        VStack(spacing: 24) {
                            headerView
                            
                            // Role Selection (Step 0)
                            if currentStep == 1 && selectedRole == .patient {
                                roleSelectionStep
                            }
                            
                            // Content based on role and step
                            if selectedRole == .patient {
                                patientSignUpFlow
                            } else {
                                doctorSignUpFlow
                            }
                        }
                        .padding(.horizontal, 30)
                        .padding(.bottom, 40)
                    }
                }
            }
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Cancel") { dismiss() }
                        .foregroundColor(.white)
                }
                
                if currentStep > 1 && selectedRole == .patient {
                    ToolbarItem(placement: .navigationBarLeading) {
                        Button {
                            withAnimation {
                                currentStep -= 1
                            }
                        } label: {
                            HStack {
                                Image(systemName: "chevron.left")
                                Text("Back")
                            }
                            .foregroundColor(.white)
                        }
                    }
                }
            }
            .alert("Sign Up Error", isPresented: $showError) {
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
        }
    }
    
    // MARK: - Header
    private var headerView: some View {
        VStack(spacing: 8) {
            Text(selectedRole == .patient ? "Patient Registration" : "Doctor Registration")
                .font(.largeTitle.bold())
                .foregroundColor(.white)
            
            if selectedRole == .patient {
                Text("Step \(currentStep) of 4")
                    .foregroundColor(.white.opacity(0.9))
                    .font(.subheadline)
            }
        }
        .padding(.top, 20)
    }
    
    // MARK: - Progress Indicator
    private var progressIndicator: some View {
        HStack(spacing: 8) {
            ForEach(1...4, id: \.self) { step in
                RoundedRectangle(cornerRadius: 4)
                    .fill(step <= currentStep ? Color.white : Color.white.opacity(0.3))
                    .frame(height: 4)
            }
        }
        .padding(.horizontal, 30)
    }
    
    // MARK: - Role Selection
    private var roleSelectionStep: some View {
        VStack(spacing: 20) {
            Text("I am registering as:")
                .font(.headline)
                .foregroundColor(.white)
                .frame(maxWidth: .infinity, alignment: .leading)
            
            HStack(spacing: 16) {
                RoleCard(
                    title: "Patient",
                    icon: "person.fill",
                    isSelected: selectedRole == .patient
                ) {
                    selectedRole = .patient
                    currentStep = 1
                }
                
                RoleCard(
                    title: "Doctor",
                    icon: "stethoscope",
                    isSelected: selectedRole == .doctor
                ) {
                    selectedRole = .doctor
                    currentStep = 1
                }
            }
            
            if selectedRole == .patient {
                nextButton(to: 2, enabled: true)
            }
        }
        .padding(.top, 20)
    }
    
    // MARK: - Patient Sign Up Flow
    @ViewBuilder
    private var patientSignUpFlow: some View {
        switch currentStep {
//        case 1:
//            roleSelectionStep
        case 2:
            PatientBasicInfoStep(
                onNext: { nextStep() }
            )
        case 3:
            PatientContactInfoStep(
                onNext: { nextStep() }
            )
        case 4:
            PatientMedicalInfoStep(
                onSignUp: { data in
                    Task { await signUpPatient(with: data) }
                }
            )
        default:
            EmptyView()
        }
    }
    
    // MARK: - Doctor Sign Up Flow
    private var doctorSignUpFlow: some View {
        DoctorSignUpStep(
            onSignUp: { data in
                Task { await signUpDoctor(with: data) }
            }
        )
    }
    
    // MARK: - Navigation
    private func nextStep() {
        withAnimation {
            currentStep += 1
        }
    }
    
    private func nextButton(to step: Int, enabled: Bool) -> some View {
        Button {
            withAnimation {
                currentStep = step
            }
        } label: {
            HStack {
                Text("Next")
                    .font(.headline)
                Image(systemName: "arrow.right.circle.fill")
            }
            .foregroundColor(.white)
            .frame(maxWidth: .infinity)
            .padding()
            .background(enabled ? Color.blue : Color.gray)
            .cornerRadius(12)
        }
        .disabled(!enabled)
    }
    
    // MARK: - Sign Up Patient
    private func signUpPatient(with data: PatientSignUpData) async {
        do {
            // Create Firebase user
            try await authManager.signUp(
                email: data.email,
                password: data.password,
                name: data.name,
                role: .patient
            )
            
            // Wait a moment for auth to complete
            try? await Task.sleep(nanoseconds: 500_000_000)
            
            // Save additional patient data to Firestore
            if let uid = authManager.user?.uid {
                var patientData: [String: Any] = [
                    "name": data.name,
                    "email": data.email,
                    "role": "patient",
                    "age": data.age,
                    "phone": data.phone,
                    "emergencyContact": data.emergencyContact,
                    "doctorID": data.doctorID,
                    "createdAt": Date().timeIntervalSince1970
                ]
                
                if !data.allergies.isEmpty {
                    patientData["allergies"] = data.allergies.joined(separator: " • ")
                }
                if !data.chronicDiseases.isEmpty {
                    patientData["chronicDiseases"] = data.chronicDiseases.joined(separator: " • ")
                }
                if !data.surgeries.isEmpty {
                    patientData["surgeries"] = data.surgeries.joined(separator: " • ")
                }
                if !data.familyHistory.isEmpty {
                    patientData["familyHistory"] = data.familyHistory
                }
                
                try await authManager.db.collection("users").document(uid).setData(patientData)
                
                // Sync to Core Data
                try await authManager.syncWithCoreData(context: context)
                
                // Update the patient with medical info and doctor assignment
                await updatePatientMedicalInfo(uid: uid, data: data)
            }
            
            dismiss()
        } catch {
            // Error handled by authManager
        }
    }
    
    // MARK: - Update Patient Medical Info
    private func updatePatientMedicalInfo(uid: String, data: PatientSignUpData) async {
        let request = Patient.fetchRequest()
        request.predicate = NSPredicate(format: "firebaseUID == %@", uid)
        
        if let patient = try? context.fetch(request).first {
            await MainActor.run {
                patient.age = Int16(data.age)
                patient.phone = data.phone
                patient.emergencyContact = data.emergencyContact
                patient.allergies = data.allergies.isEmpty ? nil : data.allergies.joined(separator: " • ")
                patient.chronicDiseases = data.chronicDiseases.isEmpty ? nil : data.chronicDiseases.joined(separator: " • ")
                patient.surgeries = data.surgeries.isEmpty ? nil : data.surgeries.joined(separator: " • ")
                patient.familyHistory = data.familyHistory.isEmpty ? nil : data.familyHistory
                
                // Assign Doctor
                if data.doctorID > 0 {
                    let doctorRequest = Doctor.fetchRequest()
                    doctorRequest.predicate = NSPredicate(format: "id == %lld", data.doctorID)
                    if let doctor = try? context.fetch(doctorRequest).first {
                        patient.doctor = doctor
                        print("✅ Assigned patient to Dr. \(doctor.name ?? "Unknown")")
                    }
                }
                
                try? context.save()
            }
        }
    }
    
    // MARK: - Sign Up Doctor
    private func signUpDoctor(with data: DoctorSignUpData) async {
        do {
            try await authManager.signUp(
                email: data.email,
                password: data.password,
                name: data.name,
                role: .doctor,
                departmentID: data.departmentID,
                specialization: data.specialization
            )
            
            try? await Task.sleep(nanoseconds: 500_000_000)
            try await authManager.syncWithCoreData(context: context)
            
            dismiss()
        } catch {
            // Error handled by authManager
        }
    }
}

// MARK: - Data Models
struct PatientSignUpData {
    var name: String = ""
    var email: String = ""
    var password: String = ""
    var confirmPassword: String = ""
    var age: Int = 25
    var phone: String = ""
    var emergencyContact: String = ""
    var doctorID: Int64 = 0
    var allergies: [String] = []
    var chronicDiseases: [String] = []
    var surgeries: [String] = []
    var familyHistory: String = ""
}

struct DoctorSignUpData {
    var name: String = ""
    var email: String = ""
    var password: String = ""
    var confirmPassword: String = ""
    var specialization: String = ""
    var departmentID: Int?
}

// MARK: - Role Card
struct RoleCard: View {
    let title: String
    let icon: String
    let isSelected: Bool
    let action: () -> Void
    
    var body: some View {
        Button(action: action) {
            VStack(spacing: 16) {
                Image(systemName: icon)
                    .font(.system(size: 50))
                    .foregroundColor(isSelected ? .blue : .white)
                
                Text(title)
                    .font(.headline)
                    .foregroundColor(isSelected ? .blue : .white)
            }
            .frame(maxWidth: .infinity)
            .padding(.vertical, 30)
            .background(isSelected ? Color.white : Color.white.opacity(0.2))
            .cornerRadius(16)
            .overlay(
                RoundedRectangle(cornerRadius: 16)
                    .stroke(isSelected ? Color.blue : Color.white.opacity(0.3), lineWidth: 2)
            )
        }
    }
}

// MARK: - Step 2: Basic Info
struct PatientBasicInfoStep: View {
    @State private var data = PatientSignUpData()
    @EnvironmentObject var authManager: AuthenticationManager
    
    let onNext: () -> Void
    
    private var isValid: Bool {
        !data.name.trimmingCharacters(in: .whitespaces).isEmpty &&
        !data.email.trimmingCharacters(in: .whitespaces).isEmpty &&
        !data.password.isEmpty &&
        data.password == data.confirmPassword &&
        data.password.count >= 6
    }
    
    var body: some View {
        VStack(spacing: 20) {
            Text("Basic Information")
                .font(.title2.bold())
                .foregroundColor(.white)
                .frame(maxWidth: .infinity, alignment: .leading)
            
            SignUpField(icon: "person.fill", placeholder: "Full Name", text: $data.name)
            SignUpField(icon: "envelope.fill", placeholder: "Email", text: $data.email)
                .textContentType(.emailAddress)
                .autocapitalization(.none)
                .keyboardType(.emailAddress)
            
            SignUpField(icon: "lock.fill", placeholder: "Password (min 6 characters)", text: $data.password, isSecure: true)
                .textContentType(.newPassword)
            
            SignUpField(icon: "lock.fill", placeholder: "Confirm Password", text: $data.confirmPassword, isSecure: true)
                .textContentType(.newPassword)
            
            if !data.password.isEmpty && data.password != data.confirmPassword {
                Text("Passwords don't match")
                    .font(.caption)
                    .foregroundColor(.red)
                    .frame(maxWidth: .infinity, alignment: .leading)
            }
            
            Button {
                saveToEnvironment(data)
                onNext()
            } label: {
                HStack {
                    Text("Next")
                        .font(.headline)
                    Image(systemName: "arrow.right.circle.fill")
                }
                .foregroundColor(.white)
                .frame(maxWidth: .infinity)
                .padding()
                .background(isValid ? Color.blue : Color.gray)
                .cornerRadius(12)
            }
            .disabled(!isValid)
        }
    }
    
    private func saveToEnvironment(_ data: PatientSignUpData) {
        UserDefaults.standard.set(data.name, forKey: "signup_name")
        UserDefaults.standard.set(data.email, forKey: "signup_email")
        UserDefaults.standard.set(data.password, forKey: "signup_password")
    }
}

// MARK: - Step 3: Contact Info + Doctor Assignment
struct PatientContactInfoStep: View {
    @State private var age: Int = 25
    @State private var phone: String = ""
    @State private var emergencyContact: String = ""
    @State private var selectedDoctor: Doctor?
    @State private var selectedDepartment: Department?
    
    @Environment(\.managedObjectContext) private var context
    
    @FetchRequest(
        sortDescriptors: [NSSortDescriptor(keyPath: \Department.name, ascending: true)]
    ) private var departments: FetchedResults<Department>
    
    @FetchRequest(
        sortDescriptors: [NSSortDescriptor(keyPath: \Doctor.name, ascending: true)]
    ) private var allDoctors: FetchedResults<Doctor>
    
    let onNext: () -> Void
    
    private var filteredDoctors: [Doctor] {
        if let dept = selectedDepartment {
            return allDoctors.filter { $0.departments?.id == dept.id }
        }
        return Array(allDoctors)
    }
    
    private var isValid: Bool {
        age >= 1 && age <= 120 &&
        !phone.trimmingCharacters(in: .whitespaces).isEmpty &&
        !emergencyContact.trimmingCharacters(in: .whitespaces).isEmpty &&
        selectedDoctor != nil
    }
    
    var body: some View {
        VStack(spacing: 20) {
            Text("Contact & Doctor Assignment")
                .font(.title2.bold())
                .foregroundColor(.white)
                .frame(maxWidth: .infinity, alignment: .leading)
            
            VStack(alignment: .leading, spacing: 12) {
                HStack {
                    Image(systemName: "calendar")
                        .foregroundColor(.white)
                    Text("Age")
                        .foregroundColor(.white)
                        .font(.headline)
                }
                
                Picker("Age", selection: $age) {
                    ForEach(1...120, id: \.self) { year in
                        Text("\(year) years").tag(year)
                    }
                }
                .pickerStyle(.wheel)
                .frame(height: 120)
                .background(Color.white.opacity(0.2))
                .cornerRadius(12)
            }
            
            SignUpField(icon: "phone.fill", placeholder: "Phone Number", text: $phone)
                .keyboardType(.phonePad)
            
            SignUpField(icon: "person.badge.shield.checkmark.fill", placeholder: "Emergency Contact (Name & Phone)", text: $emergencyContact)
            
            VStack(alignment: .leading, spacing: 8) {
                HStack {
                    Image(systemName: "cross.case.fill")
                        .foregroundColor(.white)
                    Text("Select Department")
                        .foregroundColor(.white)
                        .font(.headline)
                }
                
                Picker("Department", selection: $selectedDepartment) {
                    Text("Choose Department").tag(Department?.none)
                    ForEach(departments) { dept in
                        Text("\(dept.name ?? "Unknown") - \(dept.hospital?.name ?? "Unknown")").tag(dept as Department?)
                    }
                }
                .pickerStyle(.menu)
                .padding()
                .background(Color.white)
                .cornerRadius(12)
                .onChange(of: selectedDepartment) { _, _ in
                    selectedDoctor = nil
                }
            }
            
            if selectedDepartment != nil {
                VStack(alignment: .leading, spacing: 8) {
                    HStack {
                        Image(systemName: "stethoscope")
                            .foregroundColor(.white)
                        Text("Select Your Doctor")
                            .foregroundColor(.white)
                            .font(.headline)
                    }
                    
                    if filteredDoctors.isEmpty {
                        Text("No doctors available in this department")
                            .foregroundColor(.orange)
                            .padding()
                            .frame(maxWidth: .infinity)
                            .background(Color.white.opacity(0.2))
                            .cornerRadius(12)
                    } else {
                        ScrollView {
                            VStack(spacing: 12) {
                                ForEach(filteredDoctors) { doctor in
                                    DoctorSelectionCard(
                                        doctor: doctor,
                                        isSelected: selectedDoctor?.id == doctor.id
                                    ) {
                                        selectedDoctor = doctor
                                    }
                                }
                            }
                        }
                        .frame(maxHeight: 200)
                    }
                }
            }
            
            Spacer()
            
            Button {
                saveContactInfo()
                onNext()
            } label: {
                HStack {
                    Text("Next")
                        .font(.headline)
                    Image(systemName: "arrow.right.circle.fill")
                }
                .foregroundColor(.white)
                .frame(maxWidth: .infinity)
                .padding()
                .background(isValid ? Color.blue : Color.gray)
                .cornerRadius(12)
            }
            .disabled(!isValid)
        }
    }
    
    private func saveContactInfo() {
        UserDefaults.standard.set(age, forKey: "signup_age")
        UserDefaults.standard.set(phone, forKey: "signup_phone")
        UserDefaults.standard.set(emergencyContact, forKey: "signup_emergency")
        if let doctorID = selectedDoctor?.id {
            UserDefaults.standard.set(doctorID, forKey: "signup_doctorID")
        }
    }
}

// MARK: - Doctor Selection Card
struct DoctorSelectionCard: View {
    let doctor: Doctor
    let isSelected: Bool
    let action: () -> Void
    
    var body: some View {
        Button(action: action) {
            HStack(spacing: 16) {
                ZStack {
                    Circle()
                        .fill(isSelected ? Color.blue : Color.white.opacity(0.3))
                        .frame(width: 50, height: 50)
                    
                    Image(systemName: "stethoscope")
                        .foregroundColor(isSelected ? .white : .blue)
                        .font(.title3)
                }
                
                VStack(alignment: .leading, spacing: 4) {
                    Text("Dr. \(doctor.name ?? "Unknown")")
                        .font(.headline)
                        .foregroundColor(.white)
                    
                    if let spec = doctor.specialization {
                        Text(spec)
                            .font(.subheadline)
                            .foregroundColor(.white.opacity(0.8))
                    }
                    
                    HStack(spacing: 4) {
                        Circle()
                            .fill(doctor.is_available ? Color.green : Color.orange)
                            .frame(width: 8, height: 8)
                        Text(doctor.is_available ? "Available" : "Limited Availability")
                            .font(.caption)
                            .foregroundColor(.white.opacity(0.7))
                    }
                }
                
                Spacer()
                
                if isSelected {
                    Image(systemName: "checkmark.circle.fill")
                        .foregroundColor(.green)
                        .font(.title2)
                }
            }
            .padding()
            .background(
                isSelected ?
                    Color.blue.opacity(0.3) :
                    Color.white.opacity(0.1)
            )
            .cornerRadius(12)
            .overlay(
                RoundedRectangle(cornerRadius: 12)
                    .stroke(isSelected ? Color.blue : Color.clear, lineWidth: 2)
            )
        }
        .buttonStyle(.plain)
    }
}

// MARK: - Step 4: Medical Info
struct PatientMedicalInfoStep: View {
    @State private var selectedAllergies = Set<String>()
    @State private var customAllergy = ""
    @State private var selectedChronic = Set<String>()
    @State private var customChronic = ""
    @State private var selectedSurgeries = Set<String>()
    @State private var customSurgery = ""
    @State private var familyHistory = ""
    
    @EnvironmentObject var authManager: AuthenticationManager
    
    let onSignUp: (PatientSignUpData) -> Void
    
    private let allergies = ["Penicillin", "Sulfa Drugs", "Latex", "Peanuts", "Shellfish", "Bee Stings", "Dust Mites", "Pollen", "None"]
    private let chronic = ["Diabetes", "Hypertension", "Asthma", "Thyroid Disease", "Arthritis", "Heart Disease", "COPD", "None"]
    private let surgeries = ["Appendectomy", "C-Section", "Knee Replacement", "Gallbladder Removal", "Hernia Repair", "Tonsillectomy", "None"]
    
    var body: some View {
        VStack(spacing: 20) {
            Text("Medical History")
                .font(.title2.bold())
                .foregroundColor(.white)
                .frame(maxWidth: .infinity, alignment: .leading)
            
            Text("Optional: Help us provide better care")
                .font(.subheadline)
                .foregroundColor(.white.opacity(0.8))
                .frame(maxWidth: .infinity, alignment: .leading)
            
            ScrollView {
                VStack(spacing: 24) {
                    MedicalSection(
                        title: "Allergies",
                        icon: "cross.case.fill",
                        items: allergies,
                        selected: $selectedAllergies,
                        customText: $customAllergy,
                        customPlaceholder: "Add custom allergy..."
                    )
                    
                    MedicalSection(
                        title: "Chronic Conditions",
                        icon: "heart.text.square.fill",
                        items: chronic,
                        selected: $selectedChronic,
                        customText: $customChronic,
                        customPlaceholder: "Add custom condition..."
                    )
                    
                    MedicalSection(
                        title: "Past Surgeries",
                        icon: "cross.fill",
                        items: surgeries,
                        selected: $selectedSurgeries,
                        customText: $customSurgery,
                        customPlaceholder: "Add custom surgery..."
                    )
                    
                    VStack(alignment: .leading, spacing: 12) {
                        HStack {
                            Image(systemName: "person.3.fill")
                                .foregroundColor(.white)
                            Text("Family Medical History")
                                .font(.headline)
                                .foregroundColor(.white)
                        }
                        
                        TextEditor(text: $familyHistory)
                            .frame(height: 100)
                            .padding(8)
                            .background(Color.white.opacity(0.9))
                            .cornerRadius(12)
                    }
                }
            }
            .frame(maxHeight: 400)
            
            Button {
                let data = buildPatientData()
                onSignUp(data)
            } label: {
                HStack {
                    if authManager.isLoading {
                        ProgressView()
                            .tint(.white)
                    } else {
                        Text("Create Account")
                            .font(.headline)
                        Image(systemName: "checkmark.circle.fill")
                    }
                }
                .foregroundColor(.white)
                .frame(maxWidth: .infinity)
                .padding()
                .background(Color.green)
                .cornerRadius(12)
            }
            .disabled(authManager.isLoading)
        }
    }
    
    private func buildPatientData() -> PatientSignUpData {
        var data = PatientSignUpData()
        
        data.name = UserDefaults.standard.string(forKey: "signup_name") ?? ""
        data.email = UserDefaults.standard.string(forKey: "signup_email") ?? ""
        data.password = UserDefaults.standard.string(forKey: "signup_password") ?? ""
        data.age = UserDefaults.standard.integer(forKey: "signup_age")
        data.phone = UserDefaults.standard.string(forKey: "signup_phone") ?? ""
        data.emergencyContact = UserDefaults.standard.string(forKey: "signup_emergency") ?? ""
        data.doctorID = Int64(UserDefaults.standard.integer(forKey: "signup_doctorID"))
        
        data.allergies = Array(selectedAllergies).filter { $0 != "None" }
        data.chronicDiseases = Array(selectedChronic).filter { $0 != "None" }
        data.surgeries = Array(selectedSurgeries).filter { $0 != "None" }
        data.familyHistory = familyHistory
        
        cleanupUserDefaults()
        
        return data
    }
    
    private func cleanupUserDefaults() {
        UserDefaults.standard.removeObject(forKey: "signup_name")
        UserDefaults.standard.removeObject(forKey: "signup_email")
        UserDefaults.standard.removeObject(forKey: "signup_password")
        UserDefaults.standard.removeObject(forKey: "signup_age")
        UserDefaults.standard.removeObject(forKey: "signup_phone")
        UserDefaults.standard.removeObject(forKey: "signup_emergency")
        UserDefaults.standard.removeObject(forKey: "signup_doctorID")
    }
}

// MARK: - Medical Section Component
struct MedicalSection: View {
    let title: String
    let icon: String
    let items: [String]
    @Binding var selected: Set<String>
    @Binding var customText: String
    let customPlaceholder: String
    
    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack {
                Image(systemName: icon)
                    .foregroundColor(.white)
                Text(title)
                    .font(.headline)
                    .foregroundColor(.white)
            }
            
            LazyVGrid(columns: [GridItem(.adaptive(minimum: 100))], spacing: 8) {
                ForEach(items, id: \.self) { item in
                    Button {
                        if item == "None" {
                            selected = [item]
                        } else {
                            selected.remove("None")
                            if selected.contains(item) {
                                selected.remove(item)
                            } else {
                                selected.insert(item)
                            }
                        }
                    } label: {
                        Text(item)
                            .font(.caption)
                            .padding(.horizontal, 12)
                            .padding(.vertical, 8)
                            .background(selected.contains(item) ? Color.blue : Color.white.opacity(0.2))
                            .foregroundColor(.white)
                            .cornerRadius(8)
                    }
                }
            }
            
            HStack {
                TextField(customPlaceholder, text: $customText)
                    .padding()
                    .background(Color.white.opacity(0.9))
                    .cornerRadius(8)
                
                Button {
                    let trimmed = customText.trimmingCharacters(in: .whitespaces)
                    if !trimmed.isEmpty {
                        selected.remove("None")
                        selected.insert(trimmed.capitalized)
                        customText = ""
                    }
                } label: {
                    Text("Add")
                        .padding(.horizontal, 16)
                        .padding(.vertical, 12)
                        .background(Color.blue)
                        .foregroundColor(.white)
                        .cornerRadius(8)
                }
                .disabled(customText.trimmingCharacters(in: .whitespaces).isEmpty)
            }
        }
    }
}

// MARK: - Doctor Sign Up Step
struct DoctorSignUpStep: View {
    @State private var data = DoctorSignUpData()
    @EnvironmentObject var authManager: AuthenticationManager
    @Environment(\.managedObjectContext) private var context
    
    @FetchRequest(sortDescriptors: [NSSortDescriptor(keyPath: \Department.name, ascending: true)])
    private var departments: FetchedResults<Department>
    
    let onSignUp: (DoctorSignUpData) -> Void
    
    private var isValid: Bool {
        !data.name.trimmingCharacters(in: .whitespaces).isEmpty &&
        !data.email.trimmingCharacters(in: .whitespaces).isEmpty &&
        !data.password.isEmpty &&
        data.password == data.confirmPassword &&
        data.password.count >= 6 &&
        !data.specialization.isEmpty &&
        data.departmentID != nil
    }
    
    var body: some View {
        VStack(spacing: 20) {
            Text("Doctor Registration")
                .font(.title2.bold())
                .foregroundColor(.white)
                .frame(maxWidth: .infinity, alignment: .leading)
            
            SignUpField(icon: "person.fill", placeholder: "Full Name", text: $data.name)
            SignUpField(icon: "envelope.fill", placeholder: "Email", text: $data.email)
                .textContentType(.emailAddress)
                .autocapitalization(.none)
            SignUpField(icon: "lock.fill", placeholder: "Password", text: $data.password, isSecure: true)
            SignUpField(icon: "lock.fill", placeholder: "Confirm Password", text: $data.confirmPassword, isSecure: true)
            
            SignUpField(icon: "stethoscope", placeholder: "Specialization", text: $data.specialization)
            
            VStack(alignment: .leading, spacing: 8) {
                Text("Department")
                    .foregroundColor(.white)
                    .font(.headline)
                
                Picker("Department", selection: $data.departmentID) {
                    Text("Select Department").tag(Int?.none)
                    ForEach(departments) { dept in
                        Text("\(dept.name ?? "Unknown") - \(dept.hospital?.name ?? "")").tag(Int(dept.id) as Int?)
                    }
                }
                .pickerStyle(.menu)
                .padding()
                .background(Color.white)
                .cornerRadius(12)
            }
            
            Button {
                onSignUp(data)
            } label: {
                HStack {
                    if authManager.isLoading {
                        ProgressView()
                            .tint(.white)
                    } else {
                        Text("Create Account")
                            .font(.headline)
                        Image(systemName: "checkmark.circle.fill")
                    }
                }
                .foregroundColor(.white)
                .frame(maxWidth: .infinity)
                .padding()
                .background(isValid ? Color.blue : Color.gray)
                .cornerRadius(12)
            }
            .disabled(!isValid || authManager.isLoading)
        }
    }
}

// MARK: - Reusable Sign Up Field
struct SignUpField: View {
    let icon: String
    let placeholder: String
    @Binding var text: String
    var isSecure: Bool = false
    
    var body: some View {
        HStack(spacing: 12) {
            Image(systemName: icon)
                .foregroundColor(.blue)
                .frame(width: 24)
            
            if isSecure {
                SecureField(placeholder, text: $text)
            } else {
                TextField(placeholder, text: $text)
            }
        }
        .padding()
        .background(Color.white)
        .cornerRadius(12)
    }
}
