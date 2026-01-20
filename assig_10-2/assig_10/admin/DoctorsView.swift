//
//  DoctorsView.swift
//  assig_10
//
//  Created by Nidhi on 11/18/25.
//

import SwiftUI
import CoreData

struct DoctorsView: View {
    @Environment(\.managedObjectContext) private var context
    
    @FetchRequest(
        
        sortDescriptors: [NSSortDescriptor(keyPath: \Doctor.name, ascending: true)]
    ) private var doctors: FetchedResults<Doctor>

    @State private var searchText = ""
    @State private var showAddDoctor = false
    @State private var showDeleteAlert = false
    @State private var deleteAlertMessage = ""
    @State private var refreshID = UUID()

    // MARK: - SEARCH: Name OR Specialization (Assignment 11 Requirement)
    var filteredDoctors: [Doctor] {
        if searchText.isEmpty {
            return Array(doctors)
        }
        
        let query = searchText.lowercased().trimmingCharacters(in: .whitespaces)
        
        return doctors.filter { doctor in
            let nameMatch = doctor.name?.lowercased().contains(query) == true
            let specMatch = doctor.specialization?.lowercased().contains(query) == true
            return nameMatch || specMatch
        }
    }

    var body: some View {
        NavigationView {
            VStack {
                // Beautiful search bar with icon
                HStack {
                    Image(systemName: "magnifyingglass")
                        .foregroundColor(.secondary)
                    
                    TextField("Search by name or specialization", text: $searchText)
                        .textFieldStyle(.plain)
                        .autocapitalization(.words)
                        .disableAutocorrection(true)
                    
                    if !searchText.isEmpty {
                        Button {
                            searchText = ""
                        } label: {
                            Image(systemName: "xmark.circle.fill")
                                .foregroundColor(.secondary)
                        }
                    }
                }
                .padding(12)
                .background(Color(.systemGray6))
                .cornerRadius(12)
                .padding(.horizontal)
                .padding(.top, 8)

                List {
                    ForEach(filteredDoctors) { doctor in
                        NavigationLink {
                            DoctorDetailView(doctor: doctor, parentRefreshID: $refreshID)
                        } label: {
                            DoctorRow(doctor: doctor)
                        }
                    }
                    .onDelete(perform: deleteDoctors)
                }
                .listStyle(.plain)
                .id(refreshID)
            }
            .navigationTitle("Doctors")
            .toolbar {
                ToolbarItem(placement: .navigationBarTrailing) {
                    Button {
                        showAddDoctor = true
                    } label: {
                        Image(systemName: "plus")
                            .font(.title2)
                            .fontWeight(.semibold)
                    }
                }
            }
            .sheet(isPresented: $showAddDoctor) {
                AddEditDoctorView(onSave: { refreshID = UUID() })
            }
            .alert("Cannot Delete Doctor", isPresented: $showDeleteAlert) {
                Button("OK", role: .cancel) { }
            } message: {
                Text(deleteAlertMessage)
            }
        }
    }

    // MARK: - Delete with Active Patient Check
    private func deleteDoctors(at offsets: IndexSet) {
        for index in offsets {
            let doctor = filteredDoctors[index]
            let activePatientsCount = doctor.patients?.filter {
                ($0 as? Patient)?.discharge_date == nil
            }.count ?? 0

            if activePatientsCount > 0 {
                deleteAlertMessage = "Dr. \(doctor.name ?? "Doctor") has \(activePatientsCount) active patient(s). Cannot delete."
                showDeleteAlert = true
                continue
            }
            
            context.delete(doctor)
        }
        
        try? context.save()
    }
}

// MARK: - DOCTOR ROW (Beautiful & Informative)
struct DoctorRow: View {
    @ObservedObject var doctor: Doctor
    
    var body: some View {
        HStack(spacing: 14) {
            // Availability Icon
            Image(systemName: doctor.is_available ? "checkmark.circle.fill" : "xmark.circle.fill")
                .foregroundColor(doctor.is_available ? .green : .red)
                .font(.title2)
            
            VStack(alignment: .leading, spacing: 6) {
                Text(doctor.name ?? "Unknown Doctor")
                    .font(.headline)
                
                Text(doctor.specialization ?? "General Practice")
                    .font(.subheadline)
                    .foregroundColor(.secondary)
                
                if let dept = doctor.departments {
                    Text("\(dept.name ?? "Dept") – \(dept.hospital?.name ?? "Hospital")")
                        .font(.caption)
                        .foregroundColor(.blue)
                }
            }
            
            Spacer()
        }
        .padding(.vertical, 8)
        .contentShape(Rectangle())
    }
}
