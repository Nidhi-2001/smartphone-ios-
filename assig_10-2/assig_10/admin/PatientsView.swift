import SwiftUI
import CoreData

struct PatientsView: View {
    @Environment(\.managedObjectContext) private var context
    @FetchRequest(
        
        sortDescriptors: [NSSortDescriptor(keyPath: \Patient.admission_date, ascending: false)]
    ) private var patients: FetchedResults<Patient>

    @State private var searchText = ""
    @State private var showAddPatient = false
    @State private var showDeleteAlert = false
    @State private var deleteAlertMessage = ""
    @State private var refreshID = UUID()

    var filteredPatients: [Patient] {
        if searchText.isEmpty { return Array(patients) }
        return patients.filter {
            $0.name?.localizedCaseInsensitiveContains(searchText) == true ||
            String($0.bed_number).contains(searchText)
        }
    }

    var body: some View {
        NavigationView {
            VStack {
                TextField("Search name or bed number", text: $searchText)
                    .textFieldStyle(.roundedBorder)
                    .padding(.horizontal)

                List {
                    ForEach(filteredPatients) { patient in
                        NavigationLink {
                            PatientDetailView(patient: patient, parentRefreshID: $refreshID)
                        } label: {
                            PatientsRow(patient: patient)   // ← fixed
                        }
                    }
                    .onDelete(perform: deletePatients)
                }
                .id(refreshID)
            }
            .navigationTitle("Patients")
            .toolbar {
                ToolbarItem(placement: .navigationBarTrailing) {
                    Button { showAddPatient = true } label: { Image(systemName: "plus") }
                }
            }
            .sheet(isPresented: $showAddPatient) {
                AddEditPatientView(onSave: { refreshID = UUID() })
            }
            .alert("Cannot Delete", isPresented: $showDeleteAlert) {
                Button("OK") {}
            } message: {
                Text(deleteAlertMessage)
            }
        }
    }

    private func deletePatients(at offsets: IndexSet) {
        for index in offsets {
            let patient = filteredPatients[index]
            guard let admission = patient.admission_date else { continue }
            let daysAdmitted = -admission.timeIntervalSinceNow / (24*3600)
            if daysAdmitted > 30 {
                deleteAlertMessage = "Patient \(patient.name ?? "") was admitted more than 30 days ago."
                showDeleteAlert = true
                continue
            }
            context.delete(patient)
        }
        try? context.save()
    }
}

// MARK: - PatientRow (fixed — no more “doctor not in scope”)
struct PatientsRow: View {
    @ObservedObject var patient: Patient   // ← this is the key

    var isActive: Bool { patient.discharge_date == nil }

    var body: some View {
        HStack {
            VStack(alignment: .leading, spacing: 4) {
                Text(patient.name ?? "Unknown")
                    .font(.headline)
                Text("Bed \(patient.bed_number)")
                    .font(.subheadline)
                    .foregroundColor(.secondary)

                // Safe doctor display
                if let doctor = patient.doctor,
                   let doctorName = doctor.name {
                    Text("Dr. \(doctorName)")
                        .font(.caption)
                        .foregroundColor(.purple)
                }
            }
            Spacer()
            Image(systemName: isActive ? "bed.double.fill" : "checkmark.seal.fill")
                .foregroundColor(isActive ? .blue : .green)
                .font(.title2)
        }
    }
}
