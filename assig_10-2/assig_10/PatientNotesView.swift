//
//  PatientNotesView.swift
//  assig_10
//
//  Created by Nidhi on 12/7/25.
//


// PatientNotesView.swift
import SwiftUI
import CoreData

struct PatientNotesView: View {
    @ObservedObject var patient: Patient
    @Environment(\.managedObjectContext) private var context
    @Environment(\.dismiss) private var dismiss
    
    @State private var notes: String
    @State private var showDischargeAlert = false
    
    init(patient: Patient) {
        self.patient = patient
        _notes = State(initialValue: patient.notes ?? "")
    }
    
    var body: some View {
        Form {
            Section("Patient") {
                LabeledContent("Name", value: patient.name ?? "")
                LabeledContent("Bed", value: "\(patient.bed_number)")
                if let discharge = patient.discharge_date {
                    LabeledContent("Discharged", value: discharge, format: .dateTime)
                }
            }
            
            Section("Doctor Notes") {
                TextEditor(text: $notes)
                    .frame(height: 200)
            }
            
            if patient.discharge_date == nil {
                Section {
                    Button("Mark as Discharged") {
                        showDischargeAlert = true
                    }
                    .foregroundColor(.red)
                    .frame(maxWidth: .infinity)
                }
            }
        }
        .navigationTitle(patient.name ?? "Patient")
        .toolbar {
            ToolbarItem(placement: .confirmationAction) {
                Button("Save Notes") {
                    patient.notes = notes
                    try? context.save()
                    dismiss()
                }
            }
        }
        .alert("Discharge Patient", isPresented: $showDischargeAlert) {
            Button("Cancel", role: .cancel) {}
            Button("Discharge", role: .destructive) {
                patient.discharge_date = Date()
                try? context.save()
                dismiss()
            }
        } message: {
            Text("This patient will be marked as discharged.")
        }
    }
}
