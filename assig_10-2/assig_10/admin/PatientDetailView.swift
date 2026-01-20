//
//  PatientDetailView.swift
//  assig_10 – Cleaned: No Book Appointment here anymore
//

import SwiftUI
import CoreData

struct PatientDetailView: View {
    @ObservedObject var patient: Patient
    @Binding var parentRefreshID: UUID
    
    @State private var showEdit = false

    var body: some View {
        Form {
            Section("Patient") {
                LabeledContent("Name", value: patient.name ?? "")
                LabeledContent("Bed", value: "\(patient.bed_number)")
                LabeledContent("Admission", value: patient.admission_date ?? Date(), format: .dateTime)
                
                if let discharge = patient.discharge_date {
                    LabeledContent("Discharged", value: discharge, format: .dateTime)
                } else {
                    LabeledContent("Status", value: "Active")
                }
                
                LabeledContent("Doctor", value: (patient.doctor)?.name ?? "None")
            }
        }
        .navigationTitle(patient.name ?? "Patient")
        .toolbar {
            ToolbarItem(placement: .navigationBarTrailing) {
                Button("Edit") { showEdit = true }
            }
        }
        .sheet(isPresented: $showEdit) {
            AddEditPatientView(patient: patient, onSave: { parentRefreshID = UUID() })
        }
    }
}
