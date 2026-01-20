//
//  AppointmentsView.swift
//  assig_10 – With Join Video Call Button (No Time Limit)
//

import SwiftUI
import CoreData

struct AppointmentsView: View {
    @Environment(\.managedObjectContext) private var context
    @State private var showingBookAppointment = false
    @State private var appointmentToCancel: Appointment?
    @State private var showingCancelAlert = false
    @State private var cancelAlertMessage = ""
    
    // MARK: - Upcoming Appointments (today and future)
    @FetchRequest(
        
        sortDescriptors: [NSSortDescriptor(keyPath: \Appointment.date, ascending: true)],
        predicate: NSPredicate(format: "patient != nil && date >= %@", Date() as NSDate),
        animation: .default)
    private var upcomingAppointments: FetchedResults<Appointment>
    
    // MARK: - Past Appointments
    @FetchRequest(
        
        sortDescriptors: [NSSortDescriptor(keyPath: \Appointment.date, ascending: false)],
        predicate: NSPredicate(format: "patient != nil && date < %@", Date() as NSDate),
        animation: .default)
    private var pastAppointments: FetchedResults<Appointment>
    
    var body: some View {
        NavigationStack {
            List {
                // MARK: - Book New Button
                Section {
                    Button {
                        showingBookAppointment = true
                    } label: {
                        Label("Book New Appointment", systemImage: "plus.circle.fill")
                            .font(.title3)
                            .fontWeight(.semibold)
                            .frame(maxWidth: .infinity)
                            .padding(.vertical, 8)
                    }
                    .tint(.blue)
                }
                
                // MARK: - Upcoming
                Section("Upcoming Appointments (\(upcomingAppointments.count))") {
                    if upcomingAppointments.isEmpty {
                        Label("No upcoming appointments", systemImage: "calendar")
                            .foregroundColor(.secondary)
                    } else {
                        ForEach(upcomingAppointments) { appointment in
                            AppointmentRow(appointment: appointment)
                                .swipeActions(edge: .trailing) {
                                    if canCancel(appointment) {
                                        Button("Cancel", role: .destructive) {
                                            prepareCancel(appointment)
                                        }
                                    }
                                }
                        }
                    }
                }
                
                // MARK: - Past
                Section("Past Appointments (\(pastAppointments.count))") {
                    if pastAppointments.isEmpty {
                        Text("No past appointments")
                            .foregroundColor(.secondary)
                    } else {
                        ForEach(pastAppointments) { appointment in
                            AppointmentRow(appointment: appointment, isPast: true)
                        }
                    }
                }
            }
            .navigationTitle("Appointments")
            .navigationBarTitleDisplayMode(.large)
            .sheet(isPresented: $showingBookAppointment) {
                BookAppointmentView(patient: patient)
            }
            .alert("Cancel Appointment", isPresented: $showingCancelAlert) {
                Button("No", role: .cancel) { }
                Button("Yes, Cancel", role: .destructive) {
                    if let apt = appointmentToCancel {
                        cancelAppointment(apt)
                    }
                }
            } message: {
                Text(cancelAlertMessage)
            }
        }
    }
    
    private var patient: Patient {
        let request = Patient.fetchRequest()
        return (try? context.fetch(request).first) ?? Patient(context: context)
    }
    
    private func canCancel(_ appointment: Appointment) -> Bool {
        guard let date = appointment.date else { return false }
        let hoursUntil = date.timeIntervalSinceNow / 3600
        return hoursUntil > 2
    }
    
    private func prepareCancel(_ appointment: Appointment) {
        guard let date = appointment.date,
              let doctorName = appointment.doctor?.name else { return }
        
        let formatter = DateFormatter()
        formatter.dateStyle = .long
        formatter.timeStyle = .short
        
        cancelAlertMessage = "Cancel appointment on \(formatter.string(from: date)) with Dr. \(doctorName)?"
        appointmentToCancel = appointment
        showingCancelAlert = true
    }
    
    private func cancelAppointment(_ appointment: Appointment) {
        withAnimation {
            context.delete(appointment)
            try? context.save()
        }
        cancelAlertMessage = "Appointment cancelled successfully"
        showingCancelAlert = true
        appointmentToCancel = nil
    }
}

// MARK: - Updated AppointmentRow with Join Video Call Button (No Time Limit)
struct AppointmentRow: View {
    let appointment: Appointment
    var isPast = false
    
    private var timeRange: String {
        guard let start = appointment.date,
              let end = appointment.endDate else { return "" }
        let fmt = DateFormatter()
        fmt.timeStyle = .short
        return "\(fmt.string(from: start)) – \(fmt.string(from: end))"
    }
    
    // Always show join button for testing (no time restrictions)
    private var canJoinVideoCall: Bool {
        guard let date = appointment.date else { return false }
        return true
    }
    
    private func joinVideoCall() {
        print(appointment.videoRoomURL)
        guard let urlString = appointment.videoRoomURL,
              let url = URL(string: urlString) else { return }
        UIApplication.shared.open(url)
    }
    
    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            HStack {
                Image(systemName: "clock.fill")
                    .foregroundColor(isPast ? .secondary : .blue)
                Text(timeRange)
                    .font(.headline)
                Spacer()
                if !isPast {
                    Text("Upcoming")
                        .font(.caption)
                        .padding(6)
                        .background(Color.blue.opacity(0.2))
                        .cornerRadius(8)
                }
            }
            
            if let doctor = appointment.doctor {
                Label("Dr. \(doctor.name ?? "Unknown")", systemImage: "person.fill")
                    .font(.subheadline)
                    .foregroundColor(.primary)
            }
            
            if let reason = appointment.reason, !reason.isEmpty {
                Text(reason)
                    .font(.caption)
                    .foregroundColor(.secondary)
                    .italic()
            }
            
            // MARK: Join Video Call Button (Always Available for Testing)
            if !isPast {
                Button(action: joinVideoCall) {
                    Label("Join Video Call", systemImage: "video.fill")
                        .font(.subheadline.bold())
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, 10)
                        .background(Color.blue)
                        .foregroundColor(.white)
                        .cornerRadius(12)
                }
                .padding(.top, 8)
            }
        }
        .padding(.vertical, 4)
        .opacity(isPast ? 0.6 : 1.0)
    }
}
