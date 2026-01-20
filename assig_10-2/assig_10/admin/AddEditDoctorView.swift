//
//  AddEditDoctorView.swift
//  assig_10
//

import SwiftUI
import CoreData


struct AddEditDoctorView: View {
    @Environment(\.managedObjectContext) private var context
    @Environment(\.dismiss) private var dismiss

    @State private var name = ""
    @State private var specialization = ""
    @State private var isAvailable = true
    @State private var selectedDepartment: Department?

    let doctor: Doctor?
    let onSave: (() -> Void)?

    private var isEditing: Bool { doctor != nil }

    @FetchRequest private var departments: FetchedResults<Department>
    @FetchRequest private var currentDoctor: FetchedResults<Doctor>
    private var doctorObject: Doctor? { currentDoctor.first }

    init(doctor: Doctor? = nil, onSave: (() -> Void)? = nil) {
        self.doctor = doctor
        self.onSave = onSave

        // Fetch all departments for picker
        self._departments = FetchRequest(
            entity: Department.entity(),
            sortDescriptors: [NSSortDescriptor(keyPath: \Department.name, ascending: true)]
        )

        // Fetch the doctor being edited (if any)
        if let doc = doctor {
            self._currentDoctor = FetchRequest(
                entity: Doctor.entity(),
                sortDescriptors: [],
                predicate: NSPredicate(format: "id == %lld", doc.id)
            )
        } else {
            self._currentDoctor = FetchRequest(
                entity: Doctor.entity(),
                sortDescriptors: [],
                predicate: NSPredicate(value: false)
            )
        }
    }

    var body: some View {
        NavigationView {
            Form {
                // Doctor Name — editable only when adding
                if isEditing {
                    LabeledContent("Name", value: name)
                } else {
                    TextField("Doctor Name", text: $name)
                        .autocapitalization(.words)
                }

                // Specialization — always editable
                TextField("Specialization", text: $specialization)
                    .autocapitalization(.words)

                // Availability — always editable
                Toggle("Available", isOn: $isAvailable)
                    .toggleStyle(SwitchToggleStyle(tint: .green))

                // Department Picker — only when adding new doctor
                if isEditing {
                    if let dept = doctorObject?.departments {
                        LabeledContent("Department") {
                            Text("\(dept.name ?? "Unknown") – \(dept.hospital?.name ?? "No Hospital")")
                                .foregroundColor(.blue)
                        }
                    } else {
                        LabeledContent("Department", value: "None")
                    }
                } else {
                    Picker("Department", selection: $selectedDepartment) {
                        Text("Select Department").tag(Department?.none)
                        ForEach(departments) { dept in
                            Text("\(dept.name ?? "Unknown") – \(dept.hospital?.name ?? "No Hospital")")
                                .tag(Optional(dept))
                        }
                    }
                }
            }
            .navigationTitle(isEditing ? "Edit Doctor" : "Add New Doctor")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Cancel") { dismiss() }
                        .foregroundColor(.red)
                }
                ToolbarItem(placement: .confirmationAction) {
                    Button("Save") {
                        save()
                        onSave?()
                        dismiss()
                    }
                    .fontWeight(.semibold)
                    .disabled(saveButtonDisabled)
                }
            }
            .onAppear {
                if let d = doctorObject ?? doctor {
                    name = d.name ?? ""
                    specialization = d.specialization ?? ""
                    isAvailable = d.is_available
                    selectedDepartment = d.departments
                }
            }
        }
    }

    private var saveButtonDisabled: Bool {
        specialization.trimmingCharacters(in: .whitespaces).isEmpty ||
        (!isEditing && (name.trimmingCharacters(in: .whitespaces).isEmpty || selectedDepartment == nil))
    }

    private func save() {
        let d = doctorObject ?? Doctor(context: context)

        d.name = isEditing ? d.name : name.trimmingCharacters(in: .whitespacesAndNewlines)
        d.specialization = specialization.trimmingCharacters(in: .whitespacesAndNewlines)
        d.is_available = isAvailable

        if !isEditing {
            d.departments = selectedDepartment
        }

        if d.id == 0 {
            let count = (try? context.count(for: Doctor.fetchRequest())) ?? 0
            d.id = Int64(count + 1)
        }

        try? context.save()
    }
}
