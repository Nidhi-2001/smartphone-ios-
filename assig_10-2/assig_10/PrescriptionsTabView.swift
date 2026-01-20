// PrescriptionsTabView.swift

//
//  PrescriptionsTabView.swift
//  assig_10
//
//  Complete prescription management with edit and history features
//

import SwiftUI
import CoreData

struct PrescriptionsTabView: View {
    @ObservedObject var patient: Patient
    @Environment(\.managedObjectContext) private var context
    
    @State private var selectedSegment = 0
    @State private var showingAddPrescription = false
    @State private var editingPrescription: Prescription?
    @State private var prescriptionToMove: Prescription?
    @State private var showingMoveAlert = false
    
    // Fetch active prescriptions
    @FetchRequest private var activePrescriptions: FetchedResults<Prescription>
    
    // Fetch history prescriptions
    @FetchRequest private var historyPrescriptions: FetchedResults<Prescription>
    
    init(patient: Patient) {
        self.patient = patient
        
        // Active prescriptions
        self._activePrescriptions = FetchRequest<Prescription>(
            entity: Prescription.entity(),
            sortDescriptors: [NSSortDescriptor(keyPath: \Prescription.date, ascending: false)],
            predicate: NSPredicate(format: "patient == %@ AND isActive == YES", patient)
        )
        
        // History prescriptions
        self._historyPrescriptions = FetchRequest<Prescription>(
            entity: Prescription.entity(),
            sortDescriptors: [NSSortDescriptor(keyPath: \Prescription.date, ascending: false)],
            predicate: NSPredicate(format: "patient == %@ AND isActive == NO", patient)
        )
    }
    
    var body: some View {
        NavigationStack {
            VStack(spacing: 0) {
                // Segmented Control
                Picker("", selection: $selectedSegment) {
                    Text("Active (\(activePrescriptions.count))").tag(0)
                    Text("History (\(historyPrescriptions.count))").tag(1)
                }
                .pickerStyle(.segmented)
                .padding()
                .background(Color(.systemGroupedBackground))
                
                // Content
                if selectedSegment == 0 {
                    activePrescriptionsView
                } else {
                    historyPrescriptionsView
                }
            }
            .navigationTitle("Prescriptions")
            .navigationBarTitleDisplayMode(.large)
            .toolbar {
                ToolbarItem(placement: .navigationBarTrailing) {
                    Button {
                        showingAddPrescription = true
                    } label: {
                        Image(systemName: "plus.circle.fill")
                            .font(.title2)
                            .foregroundColor(.blue)
                    }
                }
            }
            .sheet(isPresented: $showingAddPrescription) {
                AddPrescriptionView(patient: patient)
            }
            .sheet(item: $editingPrescription) { prescription in
                EditPrescriptionView(prescription: prescription)
            }
            .alert("Move to History", isPresented: $showingMoveAlert) {
                Button("Cancel", role: .cancel) {
                    prescriptionToMove = nil
                }
                Button("Move to History") {
                    if let rx = prescriptionToMove {
                        moveToHistory(rx)
                    }
                }
            } message: {
                Text("This will mark '\(prescriptionToMove?.medicine ?? "prescription")' as completed and move it to history.")
            }
        }
    }
    
    // MARK: - Active Prescriptions View
    private var activePrescriptionsView: some View {
        Group {
            if activePrescriptions.isEmpty {
                emptyStateView(
                    icon: "pills.circle",
                    title: "No Active Prescriptions",
                    message: "Tap + to add a new prescription"
                )
            } else {
                ScrollView {
                    LazyVStack(spacing: 16) {
                        ForEach(activePrescriptions) { prescription in
                            PrescriptionCard(
                                prescription: prescription,
                                isActive: true,
                                onEdit: {
                                    editingPrescription = prescription
                                },
                                onMoveToHistory: {
                                    prescriptionToMove = prescription
                                    showingMoveAlert = true
                                }
                            )
                        }
                    }
                    .padding()
                }
            }
        }
    }
    
    // MARK: - History Prescriptions View
    private var historyPrescriptionsView: some View {
        Group {
            if historyPrescriptions.isEmpty {
                emptyStateView(
                    icon: "clock.arrow.circlepath",
                    title: "No Prescription History",
                    message: "Completed prescriptions will appear here"
                )
            } else {
                ScrollView {
                    LazyVStack(spacing: 16) {
                        ForEach(historyPrescriptions) { prescription in
                            PrescriptionCard(
                                prescription: prescription,
                                isActive: false,
                                onEdit: nil,
                                onMoveToHistory: nil
                            )
                        }
                    }
                    .padding()
                }
            }
        }
    }
    
    // MARK: - Empty State View
    private func emptyStateView(icon: String, title: String, message: String) -> some View {
        VStack(spacing: 20) {
            Image(systemName: icon)
                .font(.system(size: 80))
                .foregroundColor(.gray.opacity(0.5))
            
            Text(title)
                .font(.title2.bold())
                .foregroundColor(.primary)
            
            Text(message)
                .font(.subheadline)
                .foregroundColor(.secondary)
                .multilineTextAlignment(.center)
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .padding()
    }
    
    // MARK: - Move to History
    private func moveToHistory(_ prescription: Prescription) {
        withAnimation {
            prescription.isActive = false
            prescription.completedDate = Date()
            
            do {
                try context.save()
                
                // Haptic feedback
                let generator = UINotificationFeedbackGenerator()
                generator.notificationOccurred(.success)
            } catch {
                print("Error moving prescription to history: \(error)")
            }
        }
        
        prescriptionToMove = nil
    }
}

// MARK: - Prescription Card
struct PrescriptionCard: View {
    @ObservedObject var prescription: Prescription
    let isActive: Bool
    let onEdit: (() -> Void)?
    let onMoveToHistory: (() -> Void)?
    
    @State private var showingDetails = false
    
    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            // Header
            HStack(spacing: 12) {
                // Icon
                ZStack {
                    Circle()
                        .fill(LinearGradient(
                            colors: isActive ?
                                [Color.blue.opacity(0.2), Color.purple.opacity(0.2)] :
                                [Color.gray.opacity(0.1), Color.gray.opacity(0.05)],
                            startPoint: .topLeading,
                            endPoint: .bottomTrailing
                        ))
                        .frame(width: 50, height: 50)
                    
                    Image(systemName: isActive ? "pills.fill" : "checkmark.circle.fill")
                        .font(.title2)
                        .foregroundColor(isActive ? .blue : .green)
                }
                
                // Medicine Info
                VStack(alignment: .leading, spacing: 4) {
                    Text(prescription.medicine ?? "Unknown Medicine")
                        .font(.headline)
                        .foregroundColor(.primary)
                    
                    if let dosage = prescription.dosage {
                        Text(dosage)
                            .font(.subheadline)
                            .foregroundColor(.secondary)
                    }
                }
                
                Spacer()
                
                // Status Badge
                if isActive {
                    Text("ACTIVE")
                        .font(.caption2.bold())
                        .foregroundColor(.white)
                        .padding(.horizontal, 10)
                        .padding(.vertical, 4)
                        .background(Color.green)
                        .cornerRadius(8)
                } else {
                    Text("COMPLETED")
                        .font(.caption2.bold())
                        .foregroundColor(.white)
                        .padding(.horizontal, 10)
                        .padding(.vertical, 4)
                        .background(Color.gray)
                        .cornerRadius(8)
                }
            }
            .padding()
            
            Divider()
            
            // Details Section
            if showingDetails {
                VStack(alignment: .leading, spacing: 12) {
                    // Date Information
                    HStack {
                        Image(systemName: "calendar")
                            .foregroundColor(.blue)
                            .frame(width: 24)
                        
                        VStack(alignment: .leading, spacing: 2) {
                            Text("Prescribed")
                                .font(.caption)
                                .foregroundColor(.secondary)
                            Text(prescription.date ?? Date(), format: .dateTime.month().day().year())
                                .font(.subheadline)
                        }
                        
                        Spacer()
                        
                        if let completedDate = prescription.completedDate {
                            VStack(alignment: .trailing, spacing: 2) {
                                Text("Completed")
                                    .font(.caption)
                                    .foregroundColor(.secondary)
                                Text(completedDate, format: .dateTime.month().day().year())
                                    .font(.subheadline)
                            }
                        }
                    }
                    
                    // Doctor Information
                    if let doctor = prescription.doctor {
                        HStack {
                            Image(systemName: "stethoscope")
                                .foregroundColor(.purple)
                                .frame(width: 24)
                            
                            VStack(alignment: .leading, spacing: 2) {
                                Text("Prescribed by")
                                    .font(.caption)
                                    .foregroundColor(.secondary)
                                Text("Dr. \(doctor.name ?? "Unknown")")
                                    .font(.subheadline)
                            }
                        }
                    }
                    
                    // Notes
                    if let notes = prescription.notes, !notes.isEmpty {
                        VStack(alignment: .leading, spacing: 8) {
                            HStack {
                                Image(systemName: "note.text")
                                    .foregroundColor(.orange)
                                    .frame(width: 24)
                                
                                Text("Instructions")
                                    .font(.caption)
                                    .foregroundColor(.secondary)
                            }
                            
                            Text(notes)
                                .font(.subheadline)
                                .foregroundColor(.primary)
                                .padding()
                                .frame(maxWidth: .infinity, alignment: .leading)
                                .background(Color(.systemGray6))
                                .cornerRadius(8)
                        }
                    }
                }
                .padding()
                .background(Color(.systemGray6).opacity(0.3))
                
                Divider()
            }
            
            // Action Buttons
            HStack(spacing: 0) {
                // Show/Hide Details
                Button {
                    withAnimation(.spring(response: 0.3)) {
                        showingDetails.toggle()
                    }
                } label: {
                    HStack {
                        Image(systemName: showingDetails ? "chevron.up" : "chevron.down")
                        Text(showingDetails ? "Hide Details" : "Show Details")
                    }
                    .font(.subheadline.bold())
                    .foregroundColor(.blue)
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, 12)
                }
                
                if isActive {
                    Divider()
                    
                    // Edit Button
                    Button {
                        onEdit?()
                    } label: {
                        HStack {
                            Image(systemName: "pencil")
                            Text("Edit")
                        }
                        .font(.subheadline.bold())
                        .foregroundColor(.orange)
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, 12)
                    }
                    
                    Divider()
                    
                    // Complete Button
                    Button {
                        onMoveToHistory?()
                    } label: {
                        HStack {
                            Image(systemName: "checkmark.circle")
                            Text("Complete")
                        }
                        .font(.subheadline.bold())
                        .foregroundColor(.green)
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, 12)
                    }
                }
            }
        }
        .background(.ultraThinMaterial, in: RoundedRectangle(cornerRadius: 16, style: .continuous))
        .overlay(
            RoundedRectangle(cornerRadius: 16, style: .continuous)
                .stroke(isActive ? Color.blue.opacity(0.2) : Color.gray.opacity(0.1), lineWidth: 1)
        )
        .shadow(color: .black.opacity(0.05), radius: 8, x: 0, y: 4)
    }
}

// MARK: - Today Tab (Large, Beautiful Doses)
struct TodayDosesTab: View {
    let prescriptions: [Prescription]
    
    @State private var checkedDoses: Set<NSManagedObjectID> = []
    
    var body: some View {
        ScrollView {
            if prescriptions.isEmpty {
                emptyTodayState
            } else {
                VStack(spacing: 20) {
                    HStack {
                        Label("Today's Doses", systemImage: "clock.fill")
                            .font(.title2.bold())
                            .foregroundStyle(.blue)
                        Spacer()
                        Text("\(checkedDoses.count)/\(prescriptions.count) taken")
                            .font(.title3.bold())
                            .foregroundColor(checkedDoses.count == prescriptions.count ? .green : .secondary)
                    }
                    .padding(.horizontal)
                    
                    ForEach(prescriptions) { rx in
                        DoseCard(rx: rx, isChecked: checkedDoses.contains(rx.objectID)) {
                            toggleDose(rx)
                        }
                        .padding(.horizontal)
                    }
                }
                .padding(.vertical)
            }
        }
    }
    
    private var emptyTodayState: some View {
        VStack(spacing: 16) {
            Image(systemName: "pills.circle.fill")
                .font(.system(size: 80))
                .foregroundStyle(.blue.opacity(0.3))
            Text("No doses today")
                .font(.title2)
            Text("Enjoy your day!")
                .font(.subheadline)
                .foregroundColor(.secondary)
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .padding()
    }
    
    private func toggleDose(_ rx: Prescription) {
        if checkedDoses.contains(rx.objectID) {
            checkedDoses.remove(rx.objectID)
        } else {
            checkedDoses.insert(rx.objectID)
            UIImpactFeedbackGenerator(style: .medium).impactOccurred()
        }
    }
}

// MARK: - Dose Card (Large & Tappable)
struct DoseCard: View {
    let rx: Prescription
    let isChecked: Bool
    let onTap: () -> Void
    
    var body: some View {
        Button(action: onTap) {
            HStack(spacing: 20) {
                Image(systemName: isChecked ? "checkmark.circle.fill" : "circle")
                    .font(.system(size: 40))
                    .foregroundColor(isChecked ? .green : .secondary)
                    .symbolEffect(.bounce, value: isChecked)
                
                VStack(alignment: .leading, spacing: 8) {
                    Text(rx.medicine ?? "Unknown")
                        .font(.title2.bold())
                    if let dosage = rx.dosage {
                        Text(dosage)
                            .font(.title3)
                            .foregroundColor(.secondary)
                    }
                }
                Spacer()
            }
            .padding(24)
            .background(.regularMaterial, in: RoundedRectangle(cornerRadius: 20, style: .continuous))
            .overlay(RoundedRectangle(cornerRadius: 20).strokeBorder(Color.white.opacity(0.2), lineWidth: 1))
            .shadow(color: .black.opacity(0.06), radius: 10)
        }
        .buttonStyle(.plain)
    }
}

// MARK: - Active Tab
struct ActivePrescriptionsTab: View {
    let prescriptions: [Prescription]
    let onArchive: (Prescription) -> Void
    
    var body: some View {
        List {
            if prescriptions.isEmpty {
                Section {
                    Text("No active prescriptions")
                        .foregroundColor(.secondary)
                        .frame(maxWidth: .infinity)
                }
            } else {
                Section("Current Medications") {
                    ForEach(prescriptions) { rx in
                        PremiumPrescriptionRow(rx: rx)
                            .swipeActions(edge: .trailing) {
                                Button("Archive", role: .destructive) {
                                    onArchive(rx)
                                }
                            }
                    }
                }
            }
        }
        .listStyle(.insetGrouped)
    }
}

// MARK: - History Tab
struct HistoryPrescriptionsTab: View {
    let prescriptions: [Prescription]
    
    var body: some View {
        List {
            if prescriptions.isEmpty {
                Section {
                    EmptyPrescriptionState()
                }
            } else {
                Section("Past Prescriptions") {
                    ForEach(prescriptions) { rx in
                        PremiumPrescriptionRow(rx: rx)
                            .opacity(0.6)
                    }
                }
            }
        }
        .listStyle(.insetGrouped)
    }
}
