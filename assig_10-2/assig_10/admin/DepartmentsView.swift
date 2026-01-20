//
//  DepartmentsView.swift
//  assig_10
//
//  Created by Nidhi on 11/16/25.
//

import SwiftUI
import CoreData
import UIKit

struct DepartmentsView: View {
    @Environment(\.managedObjectContext) private var context
    @FetchRequest(
        
        sortDescriptors: [NSSortDescriptor(keyPath: \Department.name, ascending: true)]
    ) private var depts: FetchedResults<Department>
    @State private var search = ""
    @State private var showAddDept = false
    @State private var deleteError: String? = nil
    
    @State private var refreshID = UUID()
    // MARK: - SEARCH: Department name OR Hospital name
    var filtered: [Department] {
        if search.isEmpty {
            return Array(depts)
        }
        
        let lowercasedSearch = search.lowercased()
        
        return depts.filter { dept in
            // Search in department name
            let matchesDeptName = dept.name?.lowercased().contains(lowercasedSearch) == true
            
            // Search in hospital name (safely unwrap)
            let hospitalName = dept.hospital?.name?.lowercased()
            let matchesHospitalName = hospitalName?.contains(lowercasedSearch) == true
            
            return matchesDeptName || matchesHospitalName
        }
    }
    
    var body: some View {
        NavigationView {
            VStack {
                TextField("Search by department or hospital name", text: $search)
                    .textFieldStyle(.roundedBorder)
                    .padding(.horizontal)
                    .submitLabel(.search)
                List {
                    ForEach(filtered) { dept in
                        NavigationLink {
                            DeptDetail(deptID: dept.id, hospitalID: dept.hospital_id, parentRefreshID: $refreshID)
                        } label: {
                            DeptRow(dept: dept)
                        }
                    }
                    .onDelete(perform: deleteDepts)
                }
                .id(refreshID)
            }
            .navigationTitle("Departments")
            .toolbar {
                ToolbarItem(placement: .navigationBarTrailing) {
                    Button {
                        showAddDept = true
                    } label: {
                        Image(systemName: "plus")
                    }
                }
            }
            .sheet(isPresented: $showAddDept) {
                AddEditDeptView(onSave: {
                    refreshID = UUID()
                })
            }
            .alert("Delete Error", isPresented: Binding(get: { deleteError != nil }, set: { _ in deleteError = nil })) {
                Button("OK") { }
            } message: {
                Text(deleteError ?? "")
            }
        }
    }
    private func deleteDepts(at offsets: IndexSet) {
        for index in offsets {
            let dept = filtered[index]
            if dept.total_beds > 10 {
                deleteError = "Cannot delete \(dept.name ?? "department") because it has more than 10 beds."
                continue
            }
            context.delete(dept)
        }
        do {
            try context.save()
        } catch {
            deleteError = "Failed to delete: \(error.localizedDescription)"
        }
    }
}

// MARK: - DEPT ROW
struct DeptRow: View {
    let dept: Department
    
    // Fetch hospital name (unchanged)
    @FetchRequest var hospital: FetchedResults<Hospital>
    
    // New: Count active (non-discharged) patients in this department
    @FetchRequest var activePatients: FetchedResults<Patient>
    
    init(dept: Department) {
        self.dept = dept
        
        // Hospital name fetch
        self._hospital = FetchRequest(
            entity: Hospital.entity(),
            sortDescriptors: [],
            predicate: NSPredicate(format: "id == %lld", dept.hospital_id)
        )
        
        // Active patients in this department
        self._activePatients = FetchRequest(
            entity: Patient.entity(),
            sortDescriptors: [],
            predicate: NSPredicate(format: "doctor.departments == %@ AND discharge_date == nil", dept)
        )
    }
    
    private var occupiedBeds: Int {
        activePatients.count
    }
    
    private var totalBeds: Int {
        Int(dept.total_beds)
    }
    
    var body: some View {
        HStack {
            VStack(alignment: .leading, spacing: 6) {
                Text(dept.name ?? "Unnamed Department")
                    .font(.headline)
                
                Text("Hospital: \(hospital.first?.name ?? "Unknown")")
                    .font(.subheadline)
                    .foregroundColor(.secondary)
            }
            
            Spacer()
            
            // The required "15/20 beds" display
            VStack(alignment: .trailing, spacing: 4) {
                Text("\(occupiedBeds)/\(totalBeds) beds")
                    .font(.subheadline)
                    .fontWeight(.medium)
                    .foregroundColor(occupiedBeds >= totalBeds ? .red : .primary)
                
                if occupiedBeds >= totalBeds {
                    Text("FULL")
                        .font(.caption2).bold()
                        .foregroundColor(.red)
                }
            }
        }
        .padding(.vertical, 4)
    }
}

// MARK: - DEPT DETAIL
struct DeptDetail: View {
    @Environment(\.managedObjectContext) private var context
    let deptID: Int64
    let hospitalID: Int64  // NEW: Pass hospitalID to set predicate in init
    @FetchRequest private var result: FetchedResults<Department>
    @FetchRequest private var hospital: FetchedResults<Hospital>  // NEW: @FetchRequest for hospital
    private var dept: Department? { result.first }
    @State private var showEdit = false
    
    @Binding var parentRefreshID: UUID
    init(deptID: Int64, hospitalID: Int64, parentRefreshID: Binding<UUID>) {
        self.deptID = deptID
        self.hospitalID = hospitalID
        self._parentRefreshID = parentRefreshID
        self._result = FetchRequest(
            entity: Department.entity(),
            sortDescriptors: [],
            predicate: NSPredicate(format: "id == %lld", deptID)
        )
        // NEW: Set hospital fetch request in init
        self._hospital = FetchRequest(
            entity: Hospital.entity(),
            sortDescriptors: [],
            predicate: NSPredicate(format: "id == %lld", hospitalID)
        )
    }
    var body: some View {
        Group {
            if let dept = dept {
                Form {
                    Section("Details") {
                        LabeledContent("Name", value: dept.name ?? "")
                        LabeledContent("Beds", value: "\(dept.total_beds)")
                        // FIXED: Use the @FetchRequest result
                        LabeledContent("Hospital", value: hospital.first?.name ?? "Unknown")
                    }
                }
                .navigationTitle(dept.name ?? "Department")
                .toolbar {
                    ToolbarItem(placement: .navigationBarTrailing) {
                        Button("Edit") { showEdit = true }
                    }
                }
                .sheet(isPresented: $showEdit) {
                    AddEditDeptView(deptID: deptID, onSave: {
                        parentRefreshID = UUID()
                    })
                }
            } else {
                ContentUnavailableView("Not found", systemImage: "cross.case")
            }
        }
        
        .id(parentRefreshID)
    }
}

// MARK: - ADD/EDIT DEPARTMENT (with Stepper 1-100)
struct AddEditDeptView: View {
    @Environment(\.managedObjectContext) private var context
    @Environment(\.dismiss) private var dismiss

    // All hospitals for the picker
    @FetchRequest(
        
        sortDescriptors: [NSSortDescriptor(keyPath: \Hospital.name, ascending: true)]
    ) private var hospitals: FetchedResults<Hospital>

    // Form fields
    @State private var name = ""
    @State private var totalBeds: Int = 20          // <-- Stepper uses an Int
    @State private var selectedHospital: Hospital?

    // Editing support
    let deptID: Int64?
    private var isEditing: Bool { deptID != nil }
    let onSave: (() -> Void)?

    // Fetch the department we are editing (if any)
    @FetchRequest private var fetchedDept: FetchedResults<Department>
    private var department: Department? { fetchedDept.first }

    init(deptID: Int64? = nil, onSave: (() -> Void)? = nil) {
        self.deptID = deptID
        self.onSave = onSave

        // When editing → fetch the existing department
        if let id = deptID {
            self._fetchedDept = FetchRequest(
                entity: Department.entity(),
                sortDescriptors: [],
                predicate: NSPredicate(format: "id == %lld", id)
            )
        } else {
            // Add mode → empty fetch request
            self._fetchedDept = FetchRequest(
                entity: Department.entity(),
                sortDescriptors: [],
                predicate: NSPredicate(value: false)
            )
        }
    }

    var body: some View {
        NavigationView {
            Form {
                Section("Department Name") {
                    TextField("Name", text: $name)
                }

                // ----- STEPPER 1-100 -----
                Section("Total Beds") {
                    Stepper(value: $totalBeds, in: 1...100) {
                        HStack {
                            Text("Beds")
                            Spacer()
                            Text("\(totalBeds)")
                                .foregroundColor(.secondary)
                                .font(.title3).bold()
                        }
                    }
                }

                // Hospital picker (only shown when adding)
                if !isEditing {
                    Section("Hospital") {
                        Picker("Hospital", selection: $selectedHospital) {
                            Text("Select Hospital").tag(Hospital?.none)
                            ForEach(hospitals) { hospital in
                                Text(hospital.name ?? "Unnamed")
                                    .tag(Optional(hospital))
                            }
                        }
                        .pickerStyle(.menu)
                    }
                } else {
                    // In edit mode just show the current hospital (read-only)
                    if let currentHospital = department?.hospital {
                        LabeledContent("Hospital", value: currentHospital.name ?? "Unknown")
                    }
                }
            }
            .navigationTitle(isEditing ? "Edit Department" : "Add Department")
            .onAppear {
                if let dept = department {
                    name = dept.name ?? ""
                    totalBeds = Int(dept.total_beds)        // <-- Int for Stepper
                    selectedHospital = dept.hospital        // keep reference for edit mode
                }
            }
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Cancel", role: .cancel) { dismiss() }
                }
                ToolbarItem(placement: .confirmationAction) {
                    Button("Save") {
                        save()
                        onSave?()
                        dismiss()
                    }
                    .disabled(name.isEmpty || (!isEditing && selectedHospital == nil))
                }
            }
        }
    }

    // MARK: - Save Logic
    private func save() {
        let dept = department ?? Department(context: context)

        dept.name       = name
        dept.total_beds = Int64(totalBeds)               // Core Data uses Int64

        // Only set hospital relationship when creating a new department
        if !isEditing {
            dept.hospital = selectedHospital
            dept.hospital_id = selectedHospital?.id ?? 0
        }

        // Auto-increment ID for brand-new departments
        if dept.id == 0 {
            let count = (try? context.count(for: Department.fetchRequest())) ?? 0
            dept.id = Int64(count + 1)
        }

        try? context.save()
        context.refresh(dept, mergeChanges: true)
    }
}
