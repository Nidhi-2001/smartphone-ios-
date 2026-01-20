//
//  PatientEditView.swift – FULLY FIXED & COMPILES CLEAN
//

import SwiftUI
import CoreData

struct PatientEditView: View {
    @ObservedObject var patient: Patient
    @Environment(\.dismiss) private var dismiss
    @Environment(\.managedObjectContext) private var context
    
    @State private var age = 30
    @State private var phone = ""
    @State private var emergencyContact = ""
    @State private var familyHistory = ""
    
    @State private var selectedAllergies = Set<String>()
    @State private var selectedChronic = Set<String>()
    @State private var selectedSurgeries = Set<String>()
    
    @State private var customAllergy = ""
    @State private var customChronic = ""
    @State private var customSurgery = ""
    
    private let ageRange = Array(1...100)
    private let allergies = ["Penicillin", "Sulfa Drugs", "Latex", "Peanuts", "Shellfish", "Bee Stings", "Dust Mites", "Pollen"]
    private let chronic = ["Diabetes", "Hypertension", "Asthma", "Thyroid Disease", "Arthritis", "Heart Disease", "COPD", "None"]
    private let surgeries = ["Appendectomy", "C-Section", "Knee Replacement", "Gallbladder Removal", "Hernia Repair", "Tonsillectomy", "None"]
    
    var body: some View {
        NavigationStack {
            Form {
                Section("Personal Information") {
                    Picker("Age", selection: $age) {
                        ForEach(ageRange, id: \.self) { year in
                            Text("\(year) years").tag(year)
                        }
                    }
                    .pickerStyle(.wheel)
                    
                    TextField("Phone Number", text: $phone)
                        .keyboardType(.phonePad)
                    
                    TextField("Emergency Contact", text: $emergencyContact)
                }
                
                Section(header: Text("Allergies")) {
                    ForEach(allergies, id: \.self) { item in
                        MultipleSelectionRow(title: item, isSelected: selectedAllergies.contains(item)) {
                            toggle(&selectedAllergies, item)
                        }
                    }
                    
                    // ← FIXED: Now passes the actual Set via closure
                    CustomInputRow(text: $customAllergy, placeholder: "Add custom allergy...") { value in
                        selectedAllergies.insert(value)
                    }
                }
                
                Section(header: Text("Chronic Conditions")) {
                    ForEach(chronic, id: \.self) { item in
                        MultipleSelectionRow(title: item, isSelected: selectedChronic.contains(item)) {
                            toggle(&selectedChronic, item)
                        }
                    }
                    
                    CustomInputRow(text: $customChronic, placeholder: "Add custom condition...") { value in
                        selectedChronic.insert(value)
                    }
                }
                
                Section(header: Text("Past Surgeries")) {
                    ForEach(surgeries, id: \.self) { item in
                        MultipleSelectionRow(title: item, isSelected: selectedSurgeries.contains(item)) {
                            toggle(&selectedSurgeries, item)
                        }
                    }
                    
                    CustomInputRow(text: $customSurgery, placeholder: "Add custom surgery...") { value in
                        selectedSurgeries.insert(value)
                    }
                }
                
                Section("Family Medical History") {
                    TextEditor(text: $familyHistory)
                        .frame(height: 120)
                        .overlay(RoundedRectangle(cornerRadius: 8).stroke(Color(.systemGray4)))
                }
            }
            .navigationTitle("Edit Profile")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Cancel") { dismiss() }
                }
                ToolbarItem(placement: .confirmationAction) {
                    Button("Save") {
                        saveAndDismiss()
                    }
                    .fontWeight(.semibold)
                }
            }
            .onAppear(perform: loadData)
        }
    }
    
    private func toggle(_ set: inout Set<String>, _ value: String) {
        if set.contains(value) {
            set.remove(value)
        } else {
            set.insert(value)
        }
    }
    
    private func loadData() {
        age = Int(patient.age)
        phone = patient.phone ?? ""
        emergencyContact = patient.emergencyContact ?? ""
        familyHistory = patient.familyHistory ?? ""
        
        selectedAllergies = Set((patient.allergies ?? "").components(separatedBy: "•").map { $0.trimmingCharacters(in: .whitespaces) }.filter { !$0.isEmpty })
        selectedChronic = Set((patient.chronicDiseases ?? "").components(separatedBy: "•").map { $0.trimmingCharacters(in: .whitespaces) }.filter { !$0.isEmpty })
        selectedSurgeries = Set((patient.surgeries ?? "").components(separatedBy: "•").map { $0.trimmingCharacters(in: .whitespaces) }.filter { !$0.isEmpty })
    }
    
    private func saveAndDismiss() {
        patient.age = Int16(age)
        patient.phone = phone.isEmpty ? nil : phone
        patient.emergencyContact = emergencyContact.isEmpty ? nil : emergencyContact
        patient.familyHistory = familyHistory.isEmpty ? nil : familyHistory
        
        patient.allergies = selectedAllergies.isEmpty ? nil : selectedAllergies.sorted().joined(separator: " • ")
        patient.chronicDiseases = selectedChronic.isEmpty ? nil : selectedChronic.sorted().joined(separator: " • ")
        patient.surgeries = selectedSurgeries.isEmpty ? nil : selectedSurgeries.sorted().joined(separator: " • ")
        
        try? context.save()
        dismiss()
    }
}

// MARK: - Reusable Custom Input Row
struct CustomInputRow: View {
    @Binding var text: String
    let placeholder: String
    let onAdd: (String) -> Void
    
    var body: some View {
        HStack {
            TextField(placeholder, text: $text)
                .textFieldStyle(.roundedBorder)
            
            Button("Add") {
                let trimmed = text.trimmingCharacters(in: .whitespaces)
                if !trimmed.isEmpty {
                    onAdd(trimmed.capitalized)
                    text = ""
                }
            }
            .disabled(text.trimmingCharacters(in: .whitespaces).isEmpty)
        }
    }
}

// MARK: - Multi-Select Row
struct MultipleSelectionRow: View {
    let title: String
    let isSelected: Bool
    let action: () -> Void
    
    var body: some View {
        Button(action: action) {
            HStack {
                Text(title)
                Spacer()
                if isSelected {
                    Image(systemName: "checkmark")
                        .foregroundColor(.blue)
                        .fontWeight(.bold)
                }
            }
            .foregroundColor(.primary)
        }
    }
}
