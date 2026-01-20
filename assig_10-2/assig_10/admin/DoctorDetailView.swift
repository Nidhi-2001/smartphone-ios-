//
//  DoctorDetailView.swift
//  assig_10
//

import SwiftUI
import CoreData

struct DoctorDetailView: View {
    @ObservedObject var doctor: Doctor
    @Binding var parentRefreshID: UUID
    
    @State private var showEdit = false
    @State private var showAvailability = false  // ← NEW

    var body: some View {
        Form {
            Section("Doctor Info") {
                LabeledContent("Name", value: doctor.name ?? "Unknown")
                LabeledContent("Specialization", value: doctor.specialization ?? "None")
                LabeledContent("Available", value: doctor.is_available ? "Yes" : "No")

                if let dept = doctor.departments {
                    LabeledContent("Department") {
                        Text("\(dept.name ?? "Unknown Dept") – \(dept.hospital?.name ?? "Unknown Hospital")")
                            .foregroundColor(.blue)
                    }
                } else {
                    LabeledContent("Department", value: "None")
                }
            }

            // Availability Summary
            Section("Availability") {
                if let slots = doctor.appointments?.allObjects as? [Appointment],
                   let firstSlot = slots.first(where: { $0.patient == nil }) {
                    let days = Set(slots.compactMap { Calendar.current.component(.weekday, from: $0.date!) })
                    let dayNames = days.sorted().map { Calendar.current.shortWeekdaySymbols[$0 - 1] }.joined(separator: ", ")
                    
                    Text("Works: \(dayNames)")
                    Text("Hours: \(firstSlot.date!, format: .dateTime.hour().minute()) – \(firstSlot.endDate!, format: .dateTime.hour().minute())")
                } else {
                    Text("No availability set")
                        .foregroundColor(.secondary)
                }
            }
        }
        .navigationTitle(doctor.name ?? "Doctor")
        .toolbar {
            ToolbarItem(placement: .navigationBarTrailing) {
                Menu {
                    Button("Edit Profile") {
                        showEdit = true
                    }
                    
                    Button("Set Availability") {
                        showAvailability = true
                    }
                } label: {
                    Image(systemName: "ellipsis.circle")
                }
            }
        }
        .sheet(isPresented: $showEdit) {
            AddEditDoctorView(doctor: doctor, onSave: {
                parentRefreshID = UUID() // Refresh list
            })
        }
        .sheet(isPresented: $showAvailability) {
            DoctorAvailabilityView(doctor: doctor)
        }
    }
}
