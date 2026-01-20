//
//  BookAppointmentView.swift
//  assig_10
//
//  Enhanced with FREE Jitsi Meet Video Rooms
//  No API key required - Unlimited unique rooms!
//

import SwiftUI
import CoreData

struct BookAppointmentView: View {
    @ObservedObject var patient: Patient
    @Environment(\.managedObjectContext) private var context
    @Environment(\.dismiss) private var dismiss
    
    @State private var selectedDate = Date()
    @State private var selectedTimeSlot: TimeSlot?
    @State private var reason = ""
    @State private var alertMessage = ""
    @State private var showingAlert = false
    @State private var bookingSuccess = false
    @State private var availableSlots: [TimeSlot] = []
    @State private var isLoadingSlots = false
    
    @FocusState private var reasonFieldFocused: Bool
    
    private var doctor: Doctor? { patient.doctor }
    
    // Time slot structure
    struct TimeSlot: Identifiable, Equatable {
        let id = UUID()
        let startTime: Date
        let endTime: Date
        let isAvailable: Bool
        
        var timeString: String {
            let formatter = DateFormatter()
            formatter.timeStyle = .short
            return formatter.string(from: startTime)
        }
        
        var timeRangeString: String {
            let formatter = DateFormatter()
            formatter.timeStyle = .short
            return "\(formatter.string(from: startTime)) - \(formatter.string(from: endTime))"
        }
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
                        doctorInfoCard
                        dateSelectionSection
                        timeSlotsSection
                        reasonSection
                        bookButton
                        
                        Spacer(minLength: 20)
                    }
                    .padding()
                }
            }
            .navigationTitle("Book Appointment")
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
                    if bookingSuccess {
                        dismiss()
                    }
                }
            }
            .onChange(of: selectedDate) { _, _ in
                loadAvailableSlots()
            }
            .onAppear {
                loadAvailableSlots()
            }
        }
    }
    
    // MARK: - Doctor Info Card
    private var doctorInfoCard: some View {
        HStack(spacing: 16) {
            ZStack {
                Circle()
                    .fill(LinearGradient(
                        colors: [.blue.opacity(0.3), .purple.opacity(0.3)],
                        startPoint: .topLeading,
                        endPoint: .bottomTrailing
                    ))
                    .frame(width: 70, height: 70)
                
                Image(systemName: "stethoscope")
                    .font(.title)
                    .foregroundColor(.blue)
            }
            
            VStack(alignment: .leading, spacing: 6) {
                Text("Booking with")
                    .font(.caption)
                    .foregroundColor(.secondary)
                
                if let doc = doctor {
                    Text("Dr. \(doc.name ?? "Unknown")")
                        .font(.title3.bold())
                    
                    if let specialization = doc.specialization {
                        Text(specialization)
                            .font(.subheadline)
                            .foregroundColor(.blue)
                    }
                    
                    HStack(spacing: 4) {
                        Circle()
                            .fill(doc.is_available ? Color.green : Color.orange)
                            .frame(width: 8, height: 8)
                        Text(doc.is_available ? "Available" : "Limited Availability")
                            .font(.caption)
                            .foregroundColor(.secondary)
                    }
                } else {
                    Text("No doctor assigned")
                        .font(.headline)
                        .foregroundColor(.red)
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
    
    // MARK: - Date Selection Section
    private var dateSelectionSection: some View {
        VStack(alignment: .leading, spacing: 16) {
            Label("Select Date", systemImage: "calendar")
                .font(.headline)
                .foregroundColor(.primary)
            
            VStack(spacing: 0) {
                DatePicker(
                    "Appointment Date",
                    selection: $selectedDate,
                    in: Date()...,
                    displayedComponents: [.date]
                )
                .datePickerStyle(.graphical)
                .padding()
                .background(.ultraThinMaterial)
                
                Divider()
                
                HStack {
                    Image(systemName: "calendar.badge.checkmark")
                        .foregroundColor(.blue)
                    
                    VStack(alignment: .leading, spacing: 2) {
                        Text("Selected Date")
                            .font(.caption)
                            .foregroundColor(.secondary)
                        Text(selectedDate, format: .dateTime.weekday(.wide).month(.wide).day().year())
                            .font(.subheadline.bold())
                    }
                    
                    Spacer()
                }
                .padding()
                .background(Color.blue.opacity(0.05))
            }
            .background(.ultraThinMaterial, in: RoundedRectangle(cornerRadius: 16, style: .continuous))
            .overlay(
                RoundedRectangle(cornerRadius: 16, style: .continuous)
                    .stroke(Color.white.opacity(0.2), lineWidth: 1)
            )
        }
    }
    
    // MARK: - Time Slots Section
    private var timeSlotsSection: some View {
        VStack(alignment: .leading, spacing: 16) {
            HStack {
                Label("Available Time Slots", systemImage: "clock.fill")
                    .font(.headline)
                    .foregroundColor(.primary)
                
                Spacer()
                
                if isLoadingSlots {
                    ProgressView()
                        .progressViewStyle(.circular)
                        .scaleEffect(0.8)
                }
            }
            
            if availableSlots.isEmpty && !isLoadingSlots {
                VStack(spacing: 16) {
                    Image(systemName: "calendar.badge.exclamationmark")
                        .font(.system(size: 60))
                        .foregroundColor(.orange)
                    
                    Text("No Available Slots")
                        .font(.headline)
                    
                    Text("No appointment slots available on this date. Please select another date.")
                        .font(.subheadline)
                        .foregroundColor(.secondary)
                        .multilineTextAlignment(.center)
                }
                .frame(maxWidth: .infinity)
                .padding(.vertical, 40)
                .background(.ultraThinMaterial, in: RoundedRectangle(cornerRadius: 16, style: .continuous))
            } else {
                LazyVGrid(columns: [
                    GridItem(.flexible()),
                    GridItem(.flexible()),
                    GridItem(.flexible())
                ], spacing: 12) {
                    ForEach(availableSlots) { slot in
                        TimeSlotButton(
                            slot: slot,
                            isSelected: selectedTimeSlot?.id == slot.id
                        ) {
                            if slot.isAvailable {
                                withAnimation(.spring(response: 0.3)) {
                                    selectedTimeSlot = slot
                                }
                            }
                        }
                    }
                }
            }
        }
    }
    
    // MARK: - Reason Section
    private var reasonSection: some View {
        VStack(alignment: .leading, spacing: 16) {
            Label("Appointment Reason", systemImage: "text.bubble")
                .font(.headline)
                .foregroundColor(.primary)
            
            VStack(alignment: .leading, spacing: 8) {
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
                
                if reason.isEmpty {
                    Text("Optional: Describe the reason for your visit")
                        .font(.caption)
                        .foregroundColor(.secondary)
                        .padding(.horizontal, 4)
                }
            }
            .padding()
            .background(.ultraThinMaterial, in: RoundedRectangle(cornerRadius: 16, style: .continuous))
            .overlay(
                RoundedRectangle(cornerRadius: 16, style: .continuous)
                    .stroke(Color.white.opacity(0.2), lineWidth: 1)
            )
        }
    }
    
    // MARK: - Book Button
    private var bookButton: some View {
        VStack(spacing: 12) {
            Button {
                attemptBook()
            } label: {
                HStack(spacing: 12) {
                    Image(systemName: "calendar.badge.checkmark")
                        .font(.title3)
                    
                    Text("Confirm Booking")
                        .font(.headline)
                    
                    Spacer()
                    
                    if selectedTimeSlot?.isAvailable == true {
                        Image(systemName: "arrow.right.circle.fill")
                            .font(.title3)
                    }
                }
                .foregroundColor(.white)
                .padding()
                .frame(maxWidth: .infinity)
                .background(
                    LinearGradient(
                        colors: selectedTimeSlot?.isAvailable == true ?
                            [Color.blue, Color.blue.opacity(0.8)] :
                            [Color.gray.opacity(0.5), Color.gray.opacity(0.3)],
                        startPoint: .leading,
                        endPoint: .trailing
                    )
                )
                .cornerRadius(16)
                .shadow(color: selectedTimeSlot?.isAvailable == true ? .blue.opacity(0.3) : .clear, radius: 8, x: 0, y: 4)
            }
            .disabled(selectedTimeSlot?.isAvailable != true)
            .animation(.spring(response: 0.3), value: selectedTimeSlot?.id)
            
            if let slot = selectedTimeSlot {
                HStack {
                    Image(systemName: "checkmark.circle.fill")
                        .foregroundColor(.green)
                    Text("Selected: \(slot.timeRangeString)")
                        .font(.subheadline.bold())
                        .foregroundColor(.primary)
                }
                .padding()
                .frame(maxWidth: .infinity)
                .background(Color.green.opacity(0.1))
                .cornerRadius(12)
            }
            
            HStack(spacing: 4) {
                Image(systemName: "video.fill")
                    .foregroundColor(.green)
                Text("Free Jitsi Meet video room will be created")
                    .font(.caption)
                    .foregroundColor(.secondary)
            }
        }
    }
    
    // MARK: - Load Available Slots
    private func loadAvailableSlots() {
        guard let doctor = doctor else {
            availableSlots = []
            return
        }
        
        isLoadingSlots = true
        selectedTimeSlot = nil
        
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.3) {
            let calendar = Calendar.current
            var slots: [TimeSlot] = []
            
            let selectedDayOfWeek = calendar.component(.weekday, from: selectedDate)
            
            let availabilityRequest = AvailabilitySlot.fetchRequest()
            availabilityRequest.predicate = NSPredicate(
                format: "doctor == %@ AND dayOfWeek == %d",
                doctor,
                selectedDayOfWeek
            )
            
            guard let doctorAvailability = try? context.fetch(availabilityRequest),
                  let availability = doctorAvailability.first else {
                availableSlots = []
                isLoadingSlots = false
                return
            }
            
            guard let workStartTime = availability.startTime,
                  let workEndTime = availability.endTime else {
                availableSlots = []
                isLoadingSlots = false
                return
            }
            
            let startHourComponents = calendar.dateComponents([.hour, .minute], from: workStartTime)
            let endHourComponents = calendar.dateComponents([.hour, .minute], from: workEndTime)
            
            guard let startHour = startHourComponents.hour,
                  let endHour = endHourComponents.hour else {
                availableSlots = []
                isLoadingSlots = false
                return
            }
            
            for hour in startHour..<endHour {
                let slotStart = calendar.date(bySettingHour: hour, minute: 0, second: 0, of: selectedDate)!
                let slotEnd = calendar.date(byAdding: .hour, value: 1, to: slotStart)!
                
                let isFutureSlot = slotStart > Date()
                
                let windowStart = calendar.date(byAdding: .minute, value: -59, to: slotStart)!
                let windowEnd = calendar.date(byAdding: .minute, value: 59, to: slotStart)!
                
                let request = Appointment.fetchRequest()
                request.predicate = NSPredicate(
                    format: "doctor == %@ AND date >= %@ AND date <= %@",
                    doctor,
                    windowStart as NSDate,
                    windowEnd as NSDate
                )
                
                let conflicts = (try? context.fetch(request)) ?? []
                let isAvailable = conflicts.isEmpty && isFutureSlot
                
                slots.append(TimeSlot(
                    startTime: slotStart,
                    endTime: slotEnd,
                    isAvailable: isAvailable
                ))
            }
            
            availableSlots = slots
            isLoadingSlots = false
        }
    }
    
    // MARK: - Attempt Book with FREE Jitsi Room
    private func attemptBook() {
        guard let doctor = doctor,
              let slot = selectedTimeSlot,
              slot.isAvailable else {
            alertMessage = "Please select an available time slot."
            showingAlert = true
            return
        }
        
        // Final conflict check
        let calendar = Calendar.current
        let windowStart = calendar.date(byAdding: .minute, value: -59, to: slot.startTime)!
        let windowEnd = calendar.date(byAdding: .minute, value: 59, to: slot.startTime)!
        
        let finalCheck = Appointment.fetchRequest()
        finalCheck.predicate = NSPredicate(
            format: "doctor == %@ AND date >= %@ AND date <= %@",
            doctor,
            windowStart as NSDate,
            windowEnd as NSDate
        )
        
        if (try? context.count(for: finalCheck)) ?? 0 > 0 {
            alertMessage = "This slot was just taken! Please select another time."
            showingAlert = true
            loadAvailableSlots()
            return
        }
        
        // Create appointment
        let appt = Appointment(context: context)
        appt.date = slot.startTime
        appt.endDate = slot.endTime
        appt.doctor = doctor
        appt.patient = patient
        appt.reason = reason.isEmpty ? nil : reason
        
        // ✅ CREATE UNIQUE JITSI MEET ROOM - FREE & UNLIMITED!
        // No API key needed, no account needed, works immediately
        let uniqueRoomID = UUID().uuidString
        appt.videoRoomURL = "https://meet.jit.si/TeleMed-\(uniqueRoomID)"
        
        // Alternative: More readable room names
        // let patientName = (patient.name ?? "patient").replacingOccurrences(of: " ", with: "")
        // let timestamp = Int(Date().timeIntervalSince1970)
        // appt.videoRoomURL = "https://meet.jit.si/TeleMed-\(patientName)-\(timestamp)"
        
        do {
            try context.save()
            
            // Haptic feedback
            let generator = UINotificationFeedbackGenerator()
            generator.notificationOccurred(.success)
            
            let fmt = DateFormatter()
            fmt.timeStyle = .short
            
            // Extract room name for display
            let roomName = uniqueRoomID.prefix(12)
            
            alertMessage = """
            ✅ Appointment Booked Successfully!
            
            📅 \(slot.startTime.formatted(.dateTime.weekday(.wide).month(.wide).day()))
            🕐 \(fmt.string(from: slot.startTime)) - \(fmt.string(from: slot.endTime))
            👨‍⚕️ Dr. \(doctor.name ?? "Unknown")
            
            🎥 Video Room: TeleMed-\(roomName)...
            
            Free Jitsi Meet video consultation included!
            Both you and your doctor will use the same link to join.
            """
            
            bookingSuccess = true
            showingAlert = true
            
        } catch {
            alertMessage = "Failed to book appointment. Please try again."
            showingAlert = true
        }
    }
}

// MARK: - Time Slot Button Component
struct TimeSlotButton: View {
    let slot: BookAppointmentView.TimeSlot
    let isSelected: Bool
    let action: () -> Void
    
    var body: some View {
        Button(action: action) {
            VStack(spacing: 8) {
                Text(slot.timeString)
                    .font(.headline)
                    .foregroundColor(buttonForegroundColor)
                
                HStack(spacing: 4) {
                    Circle()
                        .fill(statusColor)
                        .frame(width: 6, height: 6)
                    
                    Text(slot.isAvailable ? "Open" : "Taken")
                        .font(.caption2)
                        .foregroundColor(buttonForegroundColor.opacity(0.8))
                }
            }
            .frame(maxWidth: .infinity)
            .padding(.vertical, 16)
            .background(buttonBackground)
            .overlay(
                RoundedRectangle(cornerRadius: 12, style: .continuous)
                    .stroke(borderColor, lineWidth: isSelected ? 2 : 1)
            )
            .cornerRadius(12)
            .shadow(color: shadowColor, radius: isSelected ? 8 : 0, x: 0, y: isSelected ? 4 : 0)
        }
        .disabled(!slot.isAvailable)
        .opacity(slot.isAvailable ? 1.0 : 0.5)
    }
    
    private var buttonBackground: some View {
        Group {
            if isSelected {
                LinearGradient(
                    colors: [.blue, .purple],
                    startPoint: .topLeading,
                    endPoint: .bottomTrailing
                )
            } else if slot.isAvailable {
                Color(.systemBackground)
            } else {
                Color(.systemGray5)
            }
        }
    }
    
    private var buttonForegroundColor: Color {
        isSelected ? .white : .primary
    }
    
    private var statusColor: Color {
        if !slot.isAvailable { return .red }
        return isSelected ? .white : .green
    }
    
    private var borderColor: Color {
        if isSelected { return .blue }
        if slot.isAvailable { return .green.opacity(0.3) }
        return .red.opacity(0.3)
    }
    
    private var shadowColor: Color {
        isSelected ? .blue.opacity(0.3) : .clear
    }
}
