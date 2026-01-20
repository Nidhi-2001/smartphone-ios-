//
//  DoctorPatientProfileView.swift
//  assig_10
//
//  Created by Nidhi on 12/10/25.
//


//
//  DoctorPatientProfileView.swift
//  assig_10 – Doctor's Read-Only View of Patient Profile (Medical-Focused)
//

import SwiftUI
import CoreData

struct DoctorPatientProfileView: View {
    @ObservedObject var patient: Patient
    @Environment(\.managedObjectContext) private var context
    @Environment(\.dismiss) private var dismiss
    
    @State private var showingNotesEditor = false
    @State private var showingDischargeAlert = false
    
    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(spacing: 32) {
                    // MARK: - Header + Photo
                    VStack(spacing: 16) {
                        ZStack {
                            if let data = patient.photoData as? Data,
                               let uiImage = UIImage(data: data) {
                                Image(uiImage: uiImage)
                                    .resizable()
                                    .scaledToFill()
                                    .frame(width: 120, height: 120)
                                    .clipShape(Circle())
                            } else {
                                Circle()
                                    .fill(Color(.systemGray4))
                                    .frame(width: 120, height: 120)
                                    .overlay(
                                        Image(systemName: "person.fill")
                                            .font(.system(size: 50))
                                            .foregroundColor(.gray)
                                    )
                            }
                        }
                        
                        VStack(spacing: 4) {
                            Text(patient.name ?? "Patient")
                                .font(.title2.bold())
                            Text("Bed \(patient.bed_number) • Admitted: \(patient.admission_date ?? Date(), format: .dateTime.month().day().year())")
                                .font(.subheadline)
                                .foregroundColor(.secondary)
                        }
                    }
                    .padding(.top)
                    
                    // MARK: - Status Banner
                    if let discharge = patient.discharge_date {
                        Text("Discharged on \(discharge, format: .dateTime.month().day().year())")
                            .font(.subheadline.bold())
                            .foregroundColor(.white)
                            .padding()
                            .frame(maxWidth: .infinity)
                            .background(Color.green.gradient)
                            .cornerRadius(12)
                            .padding(.horizontal)
                    } else {
                        Text("Active Patient")
                            .font(.subheadline.bold())
                            .foregroundColor(.white)
                            .padding()
                            .frame(maxWidth: .infinity)
                            .background(Color.blue.gradient)
                            .cornerRadius(12)
                            .padding(.horizontal)
                    }
                    
                    // MARK: - Personal Info Cards
                    VStack(spacing: 16) {
                        PatientInfoCard(
                            title: "Age",
                            value: patient.age > 0 ? "\(patient.age) years" : "Not set",
                            icon: "calendar"
                        )
                        
                        PatientInfoCard(
                            title: "Phone",
                            value: patient.phone ?? "Not set",
                            icon: "phone.fill",
                            action: { callPatient() }
                        )
                        
                        PatientInfoCard(
                            title: "Emergency Contact",
                            value: patient.emergencyContact ?? "Not set",
                            icon: "exclamationmark.triangle.fill"
                        )
                    }
                    
                    // MARK: - Medical Summary
                    VStack(alignment: .leading, spacing: 20) {
                        PatientSummarySection(title: "Allergies", items: allergiesArray, empty: "No known allergies", color: .red)
                        PatientSummarySection(title: "Chronic Conditions", items: chronicArray, empty: "None reported", color: .orange)
                        PatientSummarySection(title: "Past Surgeries", items: surgeriesArray, empty: "None reported", color: .purple)
                        
                        VStack(alignment: .leading, spacing: 8) {
                            Text("Family History")
                                .font(.headline)
                            Text(patient.familyHistory?.isEmpty == false ? patient.familyHistory! : "Not provided")
                                .foregroundColor(.secondary)
                                .frame(maxWidth: .infinity, alignment: .leading)
                                .padding()
                                .background(Color(.systemGray6))
                                .cornerRadius(12)
                        }
                    }
                    .padding(.horizontal)
                    
                    // MARK: - Past Prescriptions
                    VStack(alignment: .leading, spacing: 12) {
                        HStack {
                            Text("Prescriptions")
                                .font(.headline)
                            Spacer()
                            Button("Add New") { showingAddPrescription = true }
                                .font(.subheadline.bold())
                                .foregroundColor(.blue)
                        }
                        
                        let prescriptions = (patient.pastPrescriptions?.allObjects as? [Prescription] ?? [])
                            .sorted { ($0.date ?? .distantPast) > ($1.date ?? .distantPast) }
                        
                        if prescriptions.isEmpty {
                            Text("No prescriptions yet")
                                .foregroundColor(.secondary)
                        } else {
                            ForEach(prescriptions) { rx in
                                PatientPrescriptionRow(rx: rx)
                            }
                        }
                    }
                    .padding(.horizontal)
                    
                    // MARK: - Doctor Notes
                    VStack(alignment: .leading, spacing: 12) {
                        HStack {
                            Text("My Notes")
                                .font(.headline)
                            Spacer()
                            Button("Edit") { showingNotesEditor = true }
                                .font(.subheadline.bold())
                                .foregroundColor(.blue)
                        }
                        
                        Text(patient.notes?.isEmpty == false ? patient.notes! : "No notes yet")
                            .foregroundColor(.secondary)
                            .frame(maxWidth: .infinity, alignment: .leading)
                            .padding()
                            .background(Color(.systemGray6))
                            .cornerRadius(12)
                    }
                    .padding(.horizontal)
                    
                    if patient.discharge_date == nil {
                        Button("Mark as Discharged") {
                            showingDischargeAlert = true
                        }
                        .fontWeight(.semibold)
                        .foregroundColor(.white)
                        .frame(maxWidth: .infinity)
                        .padding()
                        .background(Color.red.gradient)
                        .cornerRadius(12)
                        .padding(.horizontal)
                    }
                    
                    Spacer(minLength: 100)
                }
            }
            .navigationTitle("Patient Profile")
            .navigationBarTitleDisplayMode(.large)
            .toolbar {
                ToolbarItem(placement: .navigationBarTrailing) {
                    Image(systemName: "info.circle")
                        .foregroundColor(.blue)
                }
            }
            .sheet(isPresented: $showingNotesEditor) {
                PatientNotesView(patient: patient)
            }
            .sheet(isPresented: $showingAddPrescription) {
                AddPrescriptionView(patient: patient)
            }
            .alert("Discharge Patient?", isPresented: $showingDischargeAlert) {
                Button("Cancel", role: .cancel) {}
                Button("Discharge", role: .destructive) {
                    patient.discharge_date = Date()
                    try? context.save()
                    dismiss()
                }
            } message: {
                Text("This patient will be marked as discharged and removed from active list.")
            }
        }
    }
    
    // MARK: - Computed Arrays (same as patient view)
    private var allergiesArray: [String] {
        guard let text = patient.allergies, !text.isEmpty else { return [] }
        return text.components(separatedBy: "•").map { $0.trimmingCharacters(in: .whitespaces) }.filter { !$0.isEmpty }
    }
    
    private var chronicArray: [String] {
        guard let text = patient.chronicDiseases, !text.isEmpty else { return [] }
        return text.components(separatedBy: "•").map { $0.trimmingCharacters(in: .whitespaces) }.filter { !$0.isEmpty }
    }
    
    private var surgeriesArray: [String] {
        guard let text = patient.surgeries, !text.isEmpty else { return [] }
        return text.components(separatedBy: "•").map { $0.trimmingCharacters(in: .whitespaces) }.filter { !$0.isEmpty }
    }
    
    private func callPatient() {
        guard let phone = patient.phone,
              let url = URL(string: "tel://\(phone.filter { $0.isNumber })") else { return }
        UIApplication.shared.open(url)
    }
    
    @State private var showingAddPrescription = false
}

// MARK: - Reusable Components (copy from PatientProfileView if needed, or define here)
struct PatientInfoCard: View {
    let title: String
    let value: String
    let icon: String
    var action: (() -> Void)? = nil
    
    var body: some View {
        HStack {
            Image(systemName: icon)
                .font(.title3)
                .foregroundColor(.blue)
                .frame(width: 30)
            
            VStack(alignment: .leading, spacing: 4) {
                Text(title)
                    .font(.caption)
                    .foregroundColor(.secondary)
                Text(value)
                    .font(.subheadline.bold())
            }
            
            Spacer()
            
            if let action = action {
                Image(systemName: "phone.fill")
                    .foregroundColor(.green)
                    .onTapGesture(perform: action)
            }
        }
        .padding()
        .background(Color(.systemGray6))
        .cornerRadius(16)
        .padding(.horizontal)
    }
}

struct PatientSummarySection: View {
    let title: String
    let items: [String]
    let empty: String
    let color: Color
    
    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            Text(title)
                .font(.headline)
            
            if items.isEmpty {
                Text(empty)
                    .foregroundColor(.secondary)
            } else {
                LazyVGrid(columns: [GridItem(.adaptive(minimum: 100))], spacing: 8) {
                    ForEach(items, id: \.self) { item in
                        Text(item)
                            .font(.caption)
                            .padding(.horizontal, 12)
                            .padding(.vertical, 6)
                            .background(color.opacity(0.15))
                            .foregroundColor(color)
                            .cornerRadius(8)
                    }
                }
            }
        }
    }
}

struct PatientPrescriptionRow: View {
    let rx: Prescription
    
    var body: some View {
        HStack(spacing: 12) {
            Image(systemName: "pills.fill")
                .foregroundColor(.blue)
            
            VStack(alignment: .leading, spacing: 4) {
                Text(rx.medicine ?? "Unknown")
                    .font(.subheadline.bold())
                if let dosage = rx.dosage {
                    Text(dosage)
                        .font(.caption)
                        .foregroundColor(.secondary)
                }
                Text(rx.date ?? Date(), format: .dateTime.month(.abbreviated).day().year())
                    .font(.caption2)
                    .foregroundColor(.secondary)
                if let notes = rx.notes {
                    Text(notes)
                        .font(.caption)
                        .foregroundColor(.gray)
                        .italic()
                }
            }
            Spacer()
        }
        .padding(.vertical, 6)
    }
}
