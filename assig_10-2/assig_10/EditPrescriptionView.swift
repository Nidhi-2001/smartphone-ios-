//
//  EditPrescriptionView.swift
//  assig_10
//
//  Edit existing prescriptions with validation
//  Updated to use shared components
//

import SwiftUI
import CoreData

struct EditPrescriptionView: View {
    @Environment(\.dismiss) private var dismiss
    @Environment(\.managedObjectContext) private var context
    @ObservedObject var prescription: Prescription
    
    // MARK: - Form State
    @State private var medicine = ""
    @State private var dosage = ""
    @State private var frequency = "Once Daily"
    @State private var duration = ""
    @State private var additionalNotes = ""
    @State private var prescriptionType: PrescriptionType = .oral
    
    // MARK: - UI State
    @State private var showingSuccessAlert = false
    @State private var showingErrorAlert = false
    @State private var showingDeleteAlert = false
    @State private var errorMessage = ""
    @FocusState private var focusedField: PrescriptionField?
    
    // MARK: - Validation
    private var isFormValid: Bool {
        !medicine.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty &&
        !dosage.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty
    }
    
    private var hasChanges: Bool {
        medicine != (prescription.medicine ?? "") ||
        dosage != (prescription.dosage ?? "")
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
                        // Prescription Info Header
                        prescriptionInfoHeader
                        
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
                        
                        // Action Buttons
                        actionButtons
                        
                        Spacer(minLength: 20)
                    }
                    .padding()
                }
            }
            .navigationTitle("Edit Prescription")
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
            .alert("Changes Saved", isPresented: $showingSuccessAlert) {
                Button("OK") {
                    dismiss()
                }
            } message: {
                Text("Prescription has been successfully updated.")
            }
            .alert("Error", isPresented: $showingErrorAlert) {
                Button("OK") { }
            } message: {
                Text(errorMessage)
            }
            .alert("Delete Prescription", isPresented: $showingDeleteAlert) {
                Button("Cancel", role: .cancel) { }
                Button("Delete", role: .destructive) {
                    deletePrescription()
                }
            } message: {
                Text("Are you sure you want to delete this prescription? This action cannot be undone.")
            }
            .onAppear {
                loadPrescriptionData()
            }
        }
    }
    
    // MARK: - Prescription Info Header
    private var prescriptionInfoHeader: some View {
        VStack(spacing: 12) {
            HStack {
                Image(systemName: prescription.isActive ? "pills.circle.fill" : "checkmark.circle.fill")
                    .font(.system(size: 50))
                    .foregroundColor(prescription.isActive ? .blue : .green)
                
                VStack(alignment: .leading, spacing: 4) {
                    Text("Editing Prescription")
                        .font(.headline)
                        .foregroundColor(.secondary)
                    
                    Text(prescription.medicine ?? "Unknown")
                        .font(.title2.bold())
                    
                    Text("Prescribed on \(prescription.date ?? Date(), format: .dateTime.month().day().year())")
                        .font(.caption)
                        .foregroundColor(.secondary)
                }
                
                Spacer()
            }
            
            // Status Badge
            HStack {
                Image(systemName: prescription.isActive ? "circle.fill" : "checkmark.circle.fill")
                    .font(.caption)
                Text(prescription.isActive ? "ACTIVE" : "COMPLETED")
                    .font(.caption.bold())
            }
            .foregroundColor(.white)
            .padding(.horizontal, 16)
            .padding(.vertical, 8)
            .background(prescription.isActive ? Color.green : Color.gray)
            .cornerRadius(20)
            .frame(maxWidth: .infinity, alignment: .leading)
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
                TextEditor(text: $additionalNotes)
                    .focused($focusedField, equals: .notes)
                    .frame(height: 100)
                    .padding(8)
                    .background(Color(.systemGray6))
                    .cornerRadius(12)
                    .overlay(
                        RoundedRectangle(cornerRadius: 12)
                            .stroke(focusedField == .notes ? Color.blue : Color.clear, lineWidth: 2)
                    )
                
                if additionalNotes.isEmpty {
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
    
    // MARK: - Action Buttons
    private var actionButtons: some View {
        VStack(spacing: 12) {
            // Save Button
            Button {
                savePrescription()
            } label: {
                HStack(spacing: 12) {
                    Image(systemName: "checkmark.circle.fill")
                        .font(.title3)
                    
                    Text("Save Changes")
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
            
            // Delete Button
            Button {
                showingDeleteAlert = true
            } label: {
                HStack(spacing: 12) {
                    Image(systemName: "trash.fill")
                        .font(.title3)
                    
                    Text("Delete Prescription")
                        .font(.headline)
                }
                .foregroundColor(.white)
                .padding()
                .frame(maxWidth: .infinity)
                .background(
                    LinearGradient(
                        colors: [Color.red, Color.red.opacity(0.8)],
                        startPoint: .leading,
                        endPoint: .trailing
                    )
                )
                .cornerRadius(16)
                .shadow(color: .red.opacity(0.3), radius: 8, x: 0, y: 4)
            }
        }
    }
    
    // MARK: - Load Prescription Data
    private func loadPrescriptionData() {
        medicine = prescription.medicine ?? ""
        dosage = prescription.dosage ?? ""
        
        // Parse notes to extract individual fields
        if let notes = prescription.notes {
            let lines = notes.components(separatedBy: "\n")
            
            for line in lines {
                if line.hasPrefix("Type: ") {
                    let typeString = line.replacingOccurrences(of: "Type: ", with: "")
                    prescriptionType = PrescriptionType(rawValue: typeString) ?? .oral
                } else if line.hasPrefix("Frequency: ") {
                    frequency = line.replacingOccurrences(of: "Frequency: ", with: "")
                } else if line.hasPrefix("Duration: ") {
                    duration = line.replacingOccurrences(of: "Duration: ", with: "")
                } else if line.hasPrefix("Notes: ") {
                    additionalNotes = line.replacingOccurrences(of: "Notes: ", with: "")
                }
            }
        }
    }
    
    // MARK: - Save Prescription
    private func savePrescription() {
        guard isFormValid else {
            errorMessage = "Please fill in all required fields (Medicine Name and Dosage)."
            showingErrorAlert = true
            return
        }
        
        prescription.medicine = medicine.trimmingCharacters(in: .whitespacesAndNewlines)
        prescription.dosage = dosage.trimmingCharacters(in: .whitespacesAndNewlines)
        
        // Build comprehensive notes
        var fullNotes = ""
        fullNotes += "Type: \(prescriptionType.rawValue)\n"
        fullNotes += "Frequency: \(frequency)\n"
        if !duration.isEmpty {
            fullNotes += "Duration: \(duration)\n"
        }
        if !additionalNotes.isEmpty {
            fullNotes += "Notes: \(additionalNotes.trimmingCharacters(in: .whitespacesAndNewlines))"
        }
        
        prescription.notes = fullNotes.isEmpty ? nil : fullNotes
        
        do {
            try context.save()
            
            // Haptic feedback
            let generator = UINotificationFeedbackGenerator()
            generator.notificationOccurred(.success)
            
            showingSuccessAlert = true
        } catch {
            errorMessage = "Failed to save changes: \(error.localizedDescription)"
            showingErrorAlert = true
        }
    }
    
    // MARK: - Delete Prescription
    private func deletePrescription() {
        context.delete(prescription)
        
        do {
            try context.save()
            
            // Haptic feedback
            let generator = UINotificationFeedbackGenerator()
            generator.notificationOccurred(.success)
            
            dismiss()
        } catch {
            errorMessage = "Failed to delete prescription: \(error.localizedDescription)"
            showingErrorAlert = true
        }
    }
}
