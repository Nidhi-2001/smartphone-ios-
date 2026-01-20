//
//  EditAppointmentView.swift
//  assig_10
//
//  Enhanced - PRESERVES video room URL on reschedule
//

import SwiftUI
import CoreData

struct EditAppointmentView: View {
    @ObservedObject var appointment: Appointment
    @Environment(\.managedObjectContext) private var context
    @Environment(\.dismiss) private var dismiss
    
    @State private var selectedDateTime = Date()
    @State private var reason = ""
    @State private var isDoctorAvailable = true
    @State private var showingAlert = false
    @State private var alertMessage = ""
    @State private var showingDeleteAlert = false
    @State private var isCheckingAvailability = false
    
    @FocusState private var reasonFieldFocused: Bool
    
    private var doctor: Doctor? { appointment.doctor }
    private var patient: Patient? { appointment.patient }
    
    private var canEditNow: Bool {
        guard let currentDate = appointment.date else { return false }
        return currentDate.timeIntervalSinceNow > 7200 // 2 hours
    }
    
    var body: some View {
        NavigationStack {
            ZStack {
                LinearGradient(
                    colors: [Color(.systemBackground), Color(.systemGroupedBackground)],
                    startPoint: .top,
                    endPoint: .bottom
                )
                .ignoresSafeArea()
                
                ScrollView {
                    VStack(spacing: 24) {
                        appointmentInfoCard
                        
                        if let doc = doctor {
                            doctorInfoCard(doc)
                        }
                        
                        // Video Room Info
                        videoRoomCard
                        
                        dateTimeSection
                        availabilityCard
                        reasonSection
                        actionButtons
                        
                        Spacer(minLength: 20)
                    }
                    .padding()
                }
            }
            .navigationTitle("Edit Appointment")
            .navigationBarTitleDisplayMode(.large)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button {
                        dismiss()
                    } label: {
                        HStack(spacing: 4) {
                            Image(systemName: "xmark.circle.fill")
                            Text("Cancel")
                        }
                        .foregroundColor(.red)
                    }
                }
                
                ToolbarItem(placement: .keyboard) {
                    HStack {
                        Spacer()
                        Button("Done") {
                            reasonFieldFocused = false
                        }
                        .fontWeight(.semibold)
                    }
                }
            }
            .alert(alertMessage, isPresented: $showingAlert) {
                Button("OK") {
                    if alertMessage.contains("rescheduled") {
                        dismiss()
                    }
                }
            }
            .alert("Delete Appointment", isPresented: $showingDeleteAlert) {
                Button("Cancel", role: .cancel) { }
                Button("Delete", role: .destructive) {
                    deleteAppointment()
                }
            } message: {
                Text("Are you sure you want to delete this appointment? This action cannot be undone.")
            }
            .onChange(of: selectedDateTime) { _, _ in checkAvailability() }
            .onAppear {
                selectedDateTime = appointment.date ?? Date()
                reason = appointment.reason ?? ""
                checkAvailability()
            }
        }
    }
    
    // MARK: - Video Room Card
    private var videoRoomCard: some View {
        VStack(alignment: .leading, spacing: 12) {
            Label("Video Consultation Room", systemImage: "video.fill")
                .font(.headline)
                .foregroundColor(.primary)
            
            if let videoURL = appointment.videoRoomURL {
                VStack(alignment: .leading, spacing: 8) {
                    HStack {
                        Image(systemName: "video.circle.fill")
                            .foregroundColor(.green)
                        Text("Room Created")
                            .font(.subheadline.bold())
                            .foregroundColor(.green)
                        Spacer()
                    }
                    
                    // Room ID display
                    HStack {
                        Text(extractRoomName(from: videoURL))
                            .font(.caption.monospaced())
                            .foregroundColor(.secondary)
                        
                        Spacer()
                        
                        Button {
                            UIPasteboard.general.string = videoURL
                        } label: {
                            HStack(spacing: 4) {
                                Image(systemName: "doc.on.doc")
                                Text("Copy")
                            }
                            .font(.caption)
                            .foregroundColor(.blue)
                        }
                    }
                    .padding(12)
                    .background(Color(.systemGray6))
                    .cornerRadius(8)
                    
                    Text("ℹ️ This room link stays the same even if you reschedule. Both you and your doctor will use this link to join.")
                        .font(.caption)
                        .foregroundColor(.secondary)
                        .padding(.top, 4)
                }
            } else {
                Text("No video room created")
                    .font(.subheadline)
                    .foregroundColor(.orange)
            }
        }
        .padding()
        .background(.ultraThinMaterial, in: RoundedRectangle(cornerRadius: 16, style: .continuous))
        .overlay(
            RoundedRectangle(cornerRadius: 16, style: .continuous)
                .stroke(Color.green.opacity(0.2), lineWidth: 1)
        )
        .shadow(color: .black.opacity(0.05), radius: 8, x: 0, y: 4)
    }
    
    // MARK: - Reschedule Function (PRESERVES VIDEO ROOM)
    private func attemptReschedule() {
        guard isDoctorAvailable, canEditNow else {
            alertMessage = "Cannot reschedule within 2 hours or slot is taken."
            showingAlert = true
            return
        }
        
        let calendar = Calendar.current
        let newStart = selectedDateTime
        let newEnd = calendar.date(byAdding: .hour, value: 1, to: newStart)!
        
        appointment.date = newStart
        appointment.endDate = newEnd
        appointment.reason = reason.isEmpty ? nil : reason
        
        // ✅ IMPORTANT: DO NOT regenerate videoRoomURL!
        // Keep the existing room so patient and doctor use the same link
        // The video room persists across reschedules
        
        do {
            try context.save()
            
            // Haptic feedback
            let generator = UINotificationFeedbackGenerator()
            generator.notificationOccurred(.success)
            
            let formatter = DateFormatter()
            formatter.dateStyle = .long
            formatter.timeStyle = .short
            
            alertMessage = """
            ✅ Appointment rescheduled successfully!
            
            New time: \(formatter.string(from: newStart))
            
            ℹ️ Your video room link remains the same.
            """
            showingAlert = true
        } catch {
            alertMessage = "Failed to save changes. Please try again."
            showingAlert = true
        }
    }
    
    // MARK: - Helper
    private func extractRoomName(from url: String) -> String {
        if let lastComponent = url.components(separatedBy: "/").last {
            return lastComponent
        }
        return "Room"
    }
    
    // MARK: - Delete
    private func deleteAppointment() {
        context.delete(appointment)
        
        do {
            try context.save()
            
            let generator = UINotificationFeedbackGenerator()
            generator.notificationOccurred(.success)
            
            dismiss()
        } catch {
            alertMessage = "Failed to delete appointment. Please try again."
            showingAlert = true
        }
    }
    
    // MARK: - Check Availability
    private func checkAvailability() {
        isCheckingAvailability = true
        
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.5) {
            guard let doctor = doctor else {
                isDoctorAvailable = false
                isCheckingAvailability = false
                return
            }
            
            let calendar = Calendar.current
            let windowStart = calendar.date(byAdding: .minute, value: -59, to: selectedDateTime)!
            let windowEnd = calendar.date(byAdding: .minute, value: 59, to: selectedDateTime)!
            
            let request = Appointment.fetchRequest()
            request.predicate = NSPredicate(
                format: "doctor == %@ AND date >= %@ AND date <= %@ AND self != %@",
                doctor,
                windowStart as NSDate,
                windowEnd as NSDate,
                appointment
            )
            
            let conflicts = (try? context.fetch(request)) ?? []
            isDoctorAvailable = conflicts.isEmpty
            isCheckingAvailability = false
        }
    }
    
    // MARK: - UI Components (keeping existing structure)
    private var appointmentInfoCard: some View {
        VStack(spacing: 12) {
            HStack {
                Image(systemName: "calendar.badge.clock")
                    .font(.system(size: 40))
                    .foregroundColor(.blue)
                
                VStack(alignment: .leading, spacing: 4) {
                    Text("Rescheduling Appointment")
                        .font(.headline)
                        .foregroundColor(.secondary)
                    
                    if let date = appointment.date {
                        Text("Current: \(date, format: .dateTime.month().day().hour().minute())")
                            .font(.subheadline)
                            .foregroundColor(.primary)
                    }
                }
                
                Spacer()
            }
            
            if let patient = patient {
                Divider()
                
                HStack {
                    Image(systemName: "person.circle.fill")
                        .font(.title3)
                        .foregroundColor(.purple)
                    
                    VStack(alignment: .leading, spacing: 2) {
                        Text("Patient")
                            .font(.caption)
                            .foregroundColor(.secondary)
                        Text(patient.name ?? "Unknown")
                            .font(.subheadline.bold())
                    }
                    
                    Spacer()
                }
            }
        }
        .padding()
        .background(.ultraThinMaterial, in: RoundedRectangle(cornerRadius: 16, style: .continuous))
        .overlay(
            RoundedRectangle(cornerRadius: 16, style: .continuous)
                .stroke(Color.white.opacity(0.2), lineWidth: 1)
        )
        .shadow(color: .black.opacity(0.05), radius: 8, x: 0, y: 4)
    }
    
    private func doctorInfoCard(_ doc: Doctor) -> some View {
        HStack(spacing: 16) {
            ZStack {
                Circle()
                    .fill(LinearGradient(colors: [.blue.opacity(0.3), .purple.opacity(0.3)],
                                       startPoint: .topLeading,
                                       endPoint: .bottomTrailing))
                    .frame(width: 60, height: 60)
                
                Image(systemName: "stethoscope")
                    .font(.title2)
                    .foregroundColor(.blue)
            }
            
            VStack(alignment: .leading, spacing: 4) {
                Text("Appointment With")
                    .font(.caption)
                    .foregroundColor(.secondary)
                
                Text("Dr. \(doc.name ?? "Unknown")")
                    .font(.headline)
                
                if let specialization = doc.specialization {
                    Text(specialization)
                        .font(.caption)
                        .foregroundColor(.blue)
                }
            }
            
            Spacer()
        }
        .padding()
        .background(.ultraThinMaterial, in: RoundedRectangle(cornerRadius: 16, style: .continuous))
        .overlay(
            RoundedRectangle(cornerRadius: 16, style: .continuous)
                .stroke(Color.white.opacity(0.2), lineWidth: 1)
        )
        .shadow(color: .black.opacity(0.05), radius: 8, x: 0, y: 4)
    }
    
    private var dateTimeSection: some View {
        VStack(alignment: .leading, spacing: 16) {
            Label("Select New Date & Time", systemImage: "calendar")
                .font(.headline)
                .foregroundColor(.primary)
            
            DatePicker(
                "Reschedule To",
                selection: $selectedDateTime,
                in: Date()...,
                displayedComponents: [.date, .hourAndMinute]
            )
            .datePickerStyle(.graphical)
            .padding()
            .background(.ultraThinMaterial, in: RoundedRectangle(cornerRadius: 16, style: .continuous))
            .overlay(
                RoundedRectangle(cornerRadius: 16, style: .continuous)
                    .stroke(Color.white.opacity(0.2), lineWidth: 1)
            )
        }
    }
    
    private var availabilityCard: some View {
        HStack(spacing: 16) {
            ZStack {
                Circle()
                    .fill(isDoctorAvailable ? Color.green.opacity(0.2) : Color.red.opacity(0.2))
                    .frame(width: 50, height: 50)
                
                Image(systemName: isDoctorAvailable ? "checkmark.circle.fill" : "xmark.circle.fill")
                    .font(.title2)
                    .foregroundColor(isDoctorAvailable ? .green : .red)
            }
            
            VStack(alignment: .leading, spacing: 4) {
                Text("Availability Status")
                    .font(.caption)
                    .foregroundColor(.secondary)
                
                Text(isDoctorAvailable ? "Slot Available" : "Slot Taken")
                    .font(.headline)
                    .foregroundColor(isDoctorAvailable ? .green : .red)
                
                if !isDoctorAvailable {
                    Text("Please choose another time")
                        .font(.caption)
                        .foregroundColor(.secondary)
                }
            }
            
            Spacer()
            
            if isCheckingAvailability {
                ProgressView()
            }
        }
        .padding()
        .background(.ultraThinMaterial, in: RoundedRectangle(cornerRadius: 16, style: .continuous))
        .overlay(
            RoundedRectangle(cornerRadius: 16, style: .continuous)
                .stroke((isDoctorAvailable ? Color.green : Color.red).opacity(0.3), lineWidth: 2)
        )
    }
    
    private var reasonSection: some View {
        VStack(alignment: .leading, spacing: 16) {
            Label("Appointment Reason", systemImage: "text.bubble")
                .font(.headline)
                .foregroundColor(.primary)
            
            TextEditor(text: $reason)
                .focused($reasonFieldFocused)
                .frame(height: 100)
                .padding(8)
                .background(Color(.systemGray6))
                .cornerRadius(12)
                .overlay(
                    RoundedRectangle(cornerRadius: 12)
                        .stroke(reasonFieldFocused ? Color.blue : Color.clear, lineWidth: 2)
                )
                .padding()
                .background(.ultraThinMaterial, in: RoundedRectangle(cornerRadius: 16, style: .continuous))
        }
    }
    
    private var actionButtons: some View {
        VStack(spacing: 12) {
            Button {
                attemptReschedule()
            } label: {
                HStack(spacing: 12) {
                    Image(systemName: "calendar.badge.checkmark")
                        .font(.title3)
                    Text("Confirm Reschedule")
                        .font(.headline)
                    Spacer()
                    if isDoctorAvailable && canEditNow {
                        Image(systemName: "arrow.right.circle.fill")
                            .font(.title3)
                    }
                }
                .foregroundColor(.white)
                .padding()
                .frame(maxWidth: .infinity)
                .background(
                    LinearGradient(
                        colors: (isDoctorAvailable && canEditNow) ?
                            [Color.blue, Color.blue.opacity(0.8)] :
                            [Color.gray.opacity(0.5), Color.gray.opacity(0.3)],
                        startPoint: .leading,
                        endPoint: .trailing
                    )
                )
                .cornerRadius(16)
                .shadow(color: (isDoctorAvailable && canEditNow) ? .blue.opacity(0.3) : .clear, radius: 8)
            }
            .disabled(!isDoctorAvailable || !canEditNow)
            
            Button {
                showingDeleteAlert = true
            } label: {
                HStack(spacing: 12) {
                    Image(systemName: "trash.fill")
                        .font(.title3)
                    Text("Delete Appointment")
                        .font(.headline)
                }
                .foregroundColor(.white)
                .padding()
                .frame(maxWidth: .infinity)
                .background(
                    LinearGradient(
                        colors: [Color.red, Color.red.opacity(0.8)],
                        startPoint: .leading,
                        endPoint: .trailing
                    )
                )
                .cornerRadius(16)
                .shadow(color: .red.opacity(0.3), radius: 8)
            }
            
            if !canEditNow {
                HStack {
                    Image(systemName: "exclamationmark.triangle.fill")
                        .foregroundColor(.orange)
                    Text("Cannot reschedule within 2 hours of appointment time")
                        .font(.caption)
                        .foregroundColor(.secondary)
                }
                .padding()
                .frame(maxWidth: .infinity)
                .background(Color.orange.opacity(0.1))
                .cornerRadius(12)
            }
        }
    }
}
