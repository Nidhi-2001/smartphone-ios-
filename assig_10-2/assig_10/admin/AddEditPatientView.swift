//
//  AddEditPatientView.swift
//  assig_10
//

import SwiftUI
import CoreData

struct AddEditPatientView: View {
    @Environment(\.managedObjectContext) private var context
    @Environment(\.dismiss) private var dismiss

    @FetchRequest(
        
        sortDescriptors: [NSSortDescriptor(keyPath: \Doctor.name, ascending: true)]
    ) private var doctors: FetchedResults<Doctor>

    // MARK: - Form State
    @State private var name = ""
    @State private var bedNumber = 1
    @State private var admissionDate = Date()
    @State private var dischargeDate: Date? = nil
    @State private var showDischargePicker = false
    @State private var selectedDoctor: Doctor?

    // MARK: - Alert State
    @State private var showBedConflictAlert = false
    @State private var bedConflictMessage = ""

    let patient: Patient?
    let onSave: (() -> Void)?

    private var isEditing: Bool { patient != nil }

    init(patient: Patient? = nil, onSave: (() -> Void)? = nil) {
        self.patient = patient
        self.onSave = onSave
    }

    var body: some View {
        NavigationView {
            Form {
                // MARK: Patient Name – read-only in edit mode
                Section("Patient Name") {
                    if isEditing {
                        LabeledContent("Name", value: name)
                    } else {
                        TextField("Patient Name", text: $name)
                            .autocapitalization(.words)
                    }
                }

                // MARK: Assigned Doctor – read-only in edit mode
                Section("Assigned Doctor") {
                    if isEditing {
                        if let doc = selectedDoctor {
                            LabeledContent("Doctor", value: doctorDisplayName(doc))
                        } else {
                            LabeledContent("Doctor", value: "None")
                        }
                    } else {
                        Picker("Doctor", selection: $selectedDoctor) {
                            Text("Select Doctor").tag(Doctor?.none)
                            ForEach(doctors) { doc in
                                Text(doctorDisplayName(doc))
                                    .tag(Optional(doc))
                            }
                        }
                        .pickerStyle(.menu)
                    }
                }

                // MARK: Admission Date – read-only in edit mode
                Section("Admission") {
                    if isEditing {
                        LabeledContent("Admission Date") {
                            Text(admissionDate, format: .dateTime.day().month().year())
                        }
                    } else {
                        DatePicker("Admission Date", selection: $admissionDate, displayedComponents: [.date])
                    }
                }

                // MARK: Bed Number – ALWAYS editable
                if let dept = selectedDoctor?.departments {
                    Section("Bed Assignment") {
                        Stepper("Bed Number: \(bedNumber)", value: $bedNumber, in: 1...Int(dept.total_beds))
                        Text("Available beds in \(dept.name ?? "department"): 1–\(dept.total_beds)")
                            .font(.caption)
                            .foregroundColor(.secondary)
                    }
                }

                // MARK: Discharge Status – ALWAYS editable
                Section("Discharge Status") {
                    Toggle("Discharged", isOn: $showDischargePicker)

                    if showDischargePicker {
                        DatePicker(
                            "Discharge Date",
                            selection: Binding(
                                get: { dischargeDate ?? admissionDate },
                                set: { dischargeDate = $0 }
                            ),
                            in: admissionDate...,
                            displayedComponents: .date
                        )
                        .datePickerStyle(.compact)
                    }
                }
            }
            .navigationTitle(isEditing ? "Edit Patient" : "Add New Patient")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Cancel", role: .cancel) { dismiss() }
                        .foregroundColor(.red)
                }
                ToolbarItem(placement: .confirmationAction) {
                    Button("Save") {
                        if validateBedConflict() {
                            save()
                            onSave?()
                            dismiss()
                        }
                        // Alert shown automatically if conflict
                    }
                    .fontWeight(.semibold)
                    .disabled(isSaveDisabled)
                }
            }
            .onAppear {
                if let p = patient {
                    name = p.name ?? ""
                    bedNumber = Int(p.bed_number)
                    admissionDate = p.admission_date ?? Date()
                    dischargeDate = p.discharge_date
                    showDischargePicker = p.discharge_date != nil
                    selectedDoctor = p.doctor
                }
            }
            // MARK: Bed Conflict Alert
            .alert("Bed Already Occupied", isPresented: $showBedConflictAlert) {
                Button("OK", role: .cancel) { }
            } message: {
                Text(bedConflictMessage)
                    .multilineTextAlignment(.center)
                    .font(.subheadline)
            }
        }
    }

    // MARK: - Save Button Disabled Logic
    private var isSaveDisabled: Bool {
        name.trimmingCharacters(in: .whitespaces).isEmpty ||
        selectedDoctor == nil ||
        bedNumber < 1 ||
        (showDischargePicker && (dischargeDate ?? admissionDate) < admissionDate)
    }

    // MARK: - Doctor Display Helper
    private func doctorDisplayName(_ doc: Doctor) -> String {
        let doctorName = doc.name ?? "Unknown Doctor"
        let deptName = doc.departments?.name ?? "No Department"
        return "Dr. \(doctorName) – \(deptName)"
    }

    // MARK: - Save Logic
    private func save() {
        let p = patient ?? Patient(context: context)

        if !isEditing {
            p.name = name.trimmingCharacters(in: .whitespacesAndNewlines)
            p.doctor = selectedDoctor
            p.admission_date = admissionDate
        }

        p.bed_number = Int16(bedNumber)
        p.discharge_date = showDischargePicker ? dischargeDate : nil

        if p.id == 0 {
            let count = (try? context.count(for: Patient.fetchRequest())) ?? 0
            p.id = Int64(count + 1)
        }

        try? context.save()
    }

    // MARK: - Bed Conflict Check with Alert
    private func validateBedConflict() -> Bool {
        guard let dept = selectedDoctor?.departments else { return true }

        let request = Patient.fetchRequest()
        request.predicate = NSPredicate(
            format: "doctor.departments == %@ AND bed_number == %d AND discharge_date == nil AND self != %@",
            dept,
            bedNumber,
            patient ?? NSNull()
        )

        do {
            let conflicts = try context.fetch(request)
            if conflicts.isEmpty { return true }

            let patientNames = conflicts
                .compactMap { $0.name }
                .joined(separator: ", ")

            let deptName = dept.name ?? "this department"

            bedConflictMessage = """
            Bed \(bedNumber) in \(deptName) is already occupied!

            Active patient(s): \(patientNames.isEmpty ? "Another patient" : patientNames)

            Only one active patient can use each bed.
            """

            showBedConflictAlert = true
            return false

        } catch {
            print("Error checking bed conflict: \(error)")
            return true
        }
    }
}
