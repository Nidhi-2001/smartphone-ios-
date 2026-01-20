//
//  AddPrescriptionView.swift
//  assig_10
//
//  Enhanced version with improved UI and functionality
//  Updated to use shared components
//

import SwiftUI
import CoreData

struct AddPrescriptionView: View {
    @Environment(\.dismiss) private var dismiss
    @Environment(\.managedObjectContext) private var context
    let patient: Patient
    
    // MARK: - Form State
    @State private var medicine = ""
    @State private var dosage = ""
    @State private var frequency = "Once Daily"
    @State private var duration = ""
    @State private var notes = ""
    @State private var prescriptionType: PrescriptionType = .oral
    
    // MARK: - UI State
    @State private var showingSuccessAlert = false
    @State private var showingErrorAlert = false
    @State private var errorMessage = ""
    @FocusState private var focusedField: PrescriptionField?
    
    // MARK: - Validation
    private var isFormValid: Bool {
        !medicine.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty &&
        !dosage.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty
    }
    
    // MARK: - Body
    var body: some View {
        NavigationStack {
            ZStack {
                // Background gradient
                LinearGradient(
                    colors: [Color(.systemBackground), Color(.systemGroupedBackground)],
                    startPoint: .top,
                    endPoint: .bottom
                )
                .ignoresSafeArea()
                
                ScrollView {
                    VStack(spacing: 24) {
                        // Patient Info Card
                        patientInfoCard
                        
                        // Prescription Type Selector
                        prescriptionTypeSelector
                        
                        // Medicine Details Form
                        medicineDetailsSection
                        
                        // Dosage & Frequency
                        dosageSection
                        
                        // Duration Section
                        durationSection
                        
                        // Additional Notes
                        notesSection
                        
                        // Save Button
                        saveButton
                        
                        Spacer(minLength: 20)
                    }
                    .padding()
                }
            }
            .navigationTitle("New Prescription")
            .navigationBarTitleDisplayMode(.large)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button {
                        dismiss()
                    } label: {
                        HStack(spacing: 4) {
                            Image(systemName: "xmark.circle.fill")
                            Text("Cancel")
                        }
                        .foregroundColor(.red)
                    }
                }
                
                ToolbarItem(placement: .keyboard) {
                    HStack {
                        Spacer()
                        Button("Done") {
                            focusedField = nil
                        }
                        .fontWeight(.semibold)
                    }
                }
            }
            .alert("Prescription Added", isPresented: $showingSuccessAlert) {
                Button("OK") {
                    dismiss()
                }
            } message: {
                Text("Prescription for \(medicine) has been successfully added to \(patient.name ?? "patient")'s records.")
            }
            .alert("Error", isPresented: $showingErrorAlert) {
                Button("OK") { }
            } message: {
                Text(errorMessage)
            }
        }
    }
    
    // MARK: - Patient Info Card
    private var patientInfoCard: some View {
        HStack(spacing: 16) {
            // Patient Avatar
            ZStack {
                Circle()
                    .fill(LinearGradient(colors: [.blue.opacity(0.3), .purple.opacity(0.3)],
                                       startPoint: .topLeading,
                                       endPoint: .bottomTrailing))
                    .frame(width: 60, height: 60)
                
                if let photoData = patient.photoData as? Data,
                   let uiImage = UIImage(data: photoData) {
                    Image(uiImage: uiImage)
                        .resizable()
                        .scaledToFill()
                        .frame(width: 60, height: 60)
                        .clipShape(Circle())
                } else {
                    Image(systemName: "person.fill")
                        .font(.title2)
                        .foregroundColor(.blue)
                }
            }
            
            VStack(alignment: .leading, spacing: 4) {
                Text("Prescribing for:")
                    .font(.caption)
                    .foregroundColor(.secondary)
                
                Text(patient.name ?? "Patient")
                    .font(.headline)
                
                HStack(spacing: 12) {
                    Label("Bed \(patient.bed_number)", systemImage: "bed.double.fill")
                        .font(.caption)
                        .foregroundColor(.blue)
                    
                    if let doctor = patient.doctor {
                        Label("Dr. \(doctor.name ?? "Unknown")", systemImage: "stethoscope")
                            .font(.caption)
                            .foregroundColor(.purple)
                    }
                }
            }
            
            Spacer()
        }
        .padding()
        .background(.ultraThinMaterial, in: RoundedRectangle(cornerRadius: 16, style: .continuous))
        .overlay(
            RoundedRectangle(cornerRadius: 16, style: .continuous)
                .stroke(Color.white.opacity(0.2), lineWidth: 1)
        )
        .shadow(color: .black.opacity(0.05), radius: 8, x: 0, y: 4)
    }
    
    // MARK: - Prescription Type Selector
    private var prescriptionTypeSelector: some View {
        VStack(alignment: .leading, spacing: 12) {
            Label("Prescription Type", systemImage: "list.bullet.circle.fill")
                .font(.headline)
                .foregroundColor(.primary)
            
            ScrollView(.horizontal, showsIndicators: false) {
                HStack(spacing: 12) {
                    ForEach(PrescriptionType.allCases, id: \.self) { type in
                        PrescriptionTypeButton(
                            type: type,
                            isSelected: prescriptionType == type
                        ) {
                            withAnimation(.spring(response: 0.3)) {
                                prescriptionType = type
                            }
                        }
                    }
                }
            }
        }
    }
    
    // MARK: - Medicine Details Section
    private var medicineDetailsSection: some View {
        VStack(alignment: .leading, spacing: 16) {
            Label("Medicine Details", systemImage: prescriptionType.icon)
                .font(.headline)
                .foregroundColor(.primary)
            
            VStack(spacing: 16) {
                // Medicine Name
                PrescriptionFormField(
                    icon: "pill.fill",
                    placeholder: "Medicine Name *",
                    text: $medicine,
                    focusedField: $focusedField,
                    field: .medicine
                )
                .autocapitalization(.words)
                .submitLabel(.next)
                .onSubmit {
                    focusedField = .dosage
                }
                
                // Dosage
                PrescriptionFormField(
                    icon: "scalemass.fill",
                    placeholder: "Dosage (e.g., 500mg, 10ml) *",
                    text: $dosage,
                    focusedField: $focusedField,
                    field: .dosage
                )
                .submitLabel(.next)
                .onSubmit {
                    focusedField = .duration
                }
            }
            .padding()
            .background(.ultraThinMaterial, in: RoundedRectangle(cornerRadius: 16, style: .continuous))
            .overlay(
                RoundedRectangle(cornerRadius: 16, style: .continuous)
                    .stroke(Color.white.opacity(0.2), lineWidth: 1)
            )
        }
    }
    
    // MARK: - Dosage Section
    private var dosageSection: some View {
        VStack(alignment: .leading, spacing: 16) {
            Label("Frequency", systemImage: "clock.fill")
                .font(.headline)
                .foregroundColor(.primary)
            
            VStack(spacing: 0) {
                Picker("Frequency", selection: $frequency) {
                    ForEach(PrescriptionConstants.frequencies, id: \.self) { freq in
                        Text(freq).tag(freq)
                    }
                }
                .pickerStyle(.menu)
                .tint(.blue)
                .padding()
                .background(.ultraThinMaterial)
                
                Divider()
                
                HStack {
                    Image(systemName: "info.circle.fill")
                        .foregroundColor(.blue)
                    Text("Selected: \(frequency)")
                        .font(.subheadline)
                        .foregroundColor(.secondary)
                    Spacer()
                }
                .padding()
                .background(Color.blue.opacity(0.05))
            }
            .background(.ultraThinMaterial, in: RoundedRectangle(cornerRadius: 16, style: .continuous))
            .overlay(
                RoundedRectangle(cornerRadius: 16, style: .continuous)
                    .stroke(Color.white.opacity(0.2), lineWidth: 1)
            )
        }
    }
    
    // MARK: - Duration Section
    private var durationSection: some View {
        VStack(alignment: .leading, spacing: 16) {
            Label("Duration", systemImage: "calendar.badge.clock")
                .font(.headline)
                .foregroundColor(.primary)
            
            VStack(spacing: 12) {
                PrescriptionFormField(
                    icon: "calendar",
                    placeholder: "Duration (e.g., 7 days, 2 weeks)",
                    text: $duration,
                    focusedField: $focusedField,
                    field: .duration
                )
                .submitLabel(.next)
                .onSubmit {
                    focusedField = .notes
                }
                
                // Quick duration buttons
                HStack(spacing: 8) {
                    QuickDurationButton(text: "3 days") { duration = "3 days" }
                    QuickDurationButton(text: "5 days") { duration = "5 days" }
                    QuickDurationButton(text: "7 days") { duration = "7 days" }
                    QuickDurationButton(text: "2 weeks") { duration = "2 weeks" }
                }
            }
            .padding()
            .background(.ultraThinMaterial, in: RoundedRectangle(cornerRadius: 16, style: .continuous))
            .overlay(
                RoundedRectangle(cornerRadius: 16, style: .continuous)
                    .stroke(Color.white.opacity(0.2), lineWidth: 1)
            )
        }
    }
    
    // MARK: - Notes Section
    private var notesSection: some View {
        VStack(alignment: .leading, spacing: 16) {
            Label("Additional Instructions", systemImage: "note.text")
                .font(.headline)
                .foregroundColor(.primary)
            
            VStack(alignment: .leading, spacing: 8) {
                TextEditor(text: $notes)
                    .focused($focusedField, equals: .notes)
                    .frame(height: 100)
                    .padding(8)
                    .background(Color(.systemGray6))
                    .cornerRadius(12)
                    .overlay(
                        RoundedRectangle(cornerRadius: 12)
                            .stroke(focusedField == .notes ? Color.blue : Color.clear, lineWidth: 2)
                    )
                
                if notes.isEmpty {
                    Text("Add special instructions, warnings, or patient-specific notes")
                        .font(.caption)
                        .foregroundColor(.secondary)
                        .padding(.horizontal, 4)
                }
            }
            .padding()
            .background(.ultraThinMaterial, in: RoundedRectangle(cornerRadius: 16, style: .continuous))
            .overlay(
                RoundedRectangle(cornerRadius: 16, style: .continuous)
                    .stroke(Color.white.opacity(0.2), lineWidth: 1)
            )
        }
    }
    
    // MARK: - Save Button
    private var saveButton: some View {
        Button {
            savePrescription()
        } label: {
            HStack(spacing: 12) {
                Image(systemName: "checkmark.circle.fill")
                    .font(.title3)
                
                Text("Save Prescription")
                    .font(.headline)
                
                Spacer()
                
                if isFormValid {
                    Image(systemName: "arrow.right.circle.fill")
                        .font(.title3)
                }
            }
            .foregroundColor(.white)
            .padding()
            .frame(maxWidth: .infinity)
            .background(
                LinearGradient(
                    colors: isFormValid ?
                        [Color.blue, Color.blue.opacity(0.8)] :
                        [Color.gray.opacity(0.5), Color.gray.opacity(0.3)],
                    startPoint: .leading,
                    endPoint: .trailing
                )
            )
            .cornerRadius(16)
            .shadow(color: isFormValid ? .blue.opacity(0.3) : .clear, radius: 8, x: 0, y: 4)
        }
        .disabled(!isFormValid)
        .animation(.spring(response: 0.3), value: isFormValid)
    }
    
    // MARK: - Save Function
    private func savePrescription() {
        // Validate required fields
        guard isFormValid else {
            errorMessage = "Please fill in all required fields (Medicine Name and Dosage)."
            showingErrorAlert = true
            return
        }
        
        // Create prescription
        let rx = Prescription(context: context)
        rx.medicine = medicine.trimmingCharacters(in: .whitespacesAndNewlines)
        rx.dosage = dosage.trimmingCharacters(in: .whitespacesAndNewlines)
        
        // Build comprehensive notes with all details
        var fullNotes = ""
        fullNotes += "Type: \(prescriptionType.rawValue)\n"
        fullNotes += "Frequency: \(frequency)\n"
        if !duration.isEmpty {
            fullNotes += "Duration: \(duration)\n"
        }
        if !notes.isEmpty {
            fullNotes += "Notes: \(notes.trimmingCharacters(in: .whitespacesAndNewlines))"
        }
        
        rx.notes = fullNotes.isEmpty ? nil : fullNotes
        rx.date = Date()
        rx.patient = patient
        rx.doctor = patient.doctor
        rx.isActive = true
        
        // Save to Core Data
        do {
            try context.save()
            
            // Haptic feedback
            let generator = UINotificationFeedbackGenerator()
            generator.notificationOccurred(.success)
            
            showingSuccessAlert = true
        } catch {
            errorMessage = "Failed to save prescription: \(error.localizedDescription)"
            showingErrorAlert = true
        }
    }
}
