//
// PatientDashboardView.swift
// Complete patient dashboard with proper data loading
//

import SwiftUI
import CoreData

struct PatientDashboardView: View {
    @ObservedObject var patient: Patient
    let onLogout: () -> Void
    
    @Environment(\.managedObjectContext) private var context
    @State private var showingBookAppointment = false
    
    var body: some View {
        TabView {
            DashboardTabView(patient: patient, showingBookAppointment: $showingBookAppointment)
                .tabItem { Label("Dashboard", systemImage: "house.fill") }
            
            PatientAppointmentsView(patient: patient, showingBookAppointment: $showingBookAppointment)
                .tabItem { Label("Appointments", systemImage: "calendar") }
            
            PrescriptionsTabView(patient: patient)
                .tabItem { Label("Prescriptions", systemImage: "pills.fill") }
            
            PatientChatListView(patient: patient)
                .tabItem { Label("Messages", systemImage: "message.fill") }
            
            PatientProfileView(patient: patient, onLogout: onLogout)
                .tabItem { Label("Profile", systemImage: "person.circle") }
        }
        .tint(.blue)
        .sheet(isPresented: $showingBookAppointment) {
            if patient.doctor != nil {
                BookAppointmentView(patient: patient)
            } else {
                NoDoctorView()
            }
        }
    }
}

// MARK: - No Doctor View
struct NoDoctorView: View {
    @Environment(\.dismiss) private var dismiss
    
    var body: some View {
        NavigationStack {
            VStack(spacing: 20) {
                Image(systemName: "exclamationmark.triangle.fill")
                    .font(.system(size: 80))
                    .foregroundColor(.orange)
                    .symbolEffect(.pulse)
                
                Text("No Doctor Assigned")
                    .font(.title.bold())
                
                Text("You need an assigned doctor to book appointments. Please contact hospital administration.")
                    .multilineTextAlignment(.center)
                    .foregroundColor(.secondary)
                    .padding(.horizontal)
                
                Button("OK") {
                    dismiss()
                }
                .buttonStyle(.borderedProminent)
            }
            .padding()
            .navigationTitle("Cannot Book")
            .navigationBarTitleDisplayMode(.inline)
        }
    }
}

// MARK: - Dashboard Tab
struct DashboardTabView: View {
    @ObservedObject var patient: Patient
    @Binding var showingBookAppointment: Bool
    @State private var animate = false
    
    private var displayName: String {
        patient.name ?? "Patient"
    }
    
    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(spacing: 20) {
                    // Welcome Header
                    VStack(spacing: 8) {
                        Text("Welcome, \(displayName)!")
                            .font(.largeTitle.bold())
                            .foregroundStyle(LinearGradient(
                                colors: [.blue, .purple],
                                startPoint: .leading,
                                endPoint: .trailing
                            ))
                        
                        Text("Your health dashboard")
                            .font(.subheadline)
                            .foregroundColor(.secondary)
                    }
                    .padding()
                    
                    // Patient Info Card
                    InfoCard(patient: patient)
                        .padding(.horizontal)
                    
                    // Quick Action Cards
                    LazyVGrid(columns: [GridItem(.flexible()), GridItem(.flexible())], spacing: 16) {
                        ActionCard(
                            title: "Book Appointment",
                            icon: "calendar.badge.plus",
                            color: .blue
                        ) {
                            showingBookAppointment = true
                            UIImpactFeedbackGenerator(style: .medium).impactOccurred()
                        }
                        
                        ActionCard(
                            title: "Prescriptions",
                            icon: "pills.fill",
                            color: .green
                        ) {
                            // Navigate to prescriptions tab
                        }
                        
                        ActionCard(
                            title: "My Doctor",
                            icon: "stethoscope",
                            color: .purple
                        ) {
                            // Show doctor info
                        }
                        
                        ActionCard(
                            title: "Medical Records",
                            icon: "doc.text.fill",
                            color: .orange
                        ) {
                            // Show records
                        }
                    }
                    .padding(.horizontal)
                    
                    // Privacy Notice
                    VStack(spacing: 8) {
                        HStack(spacing: 8) {
                            Image(systemName: "lock.shield.fill")
                                .foregroundColor(.green)
                            Text("Your data is private and secure")
                                .font(.caption)
                                .foregroundColor(.secondary)
                        }
                        
                        Text("All medical information is stored locally on your device for privacy.")
                            .font(.caption2)
                            .foregroundColor(.secondary)
                            .multilineTextAlignment(.center)
                    }
                    .padding()
                    .background(Color(.systemGray6))
                    .cornerRadius(12)
                    .padding(.horizontal)
                }
                .padding(.vertical)
            }
            .navigationTitle("Dashboard")
        }
        .onAppear {
            withAnimation(.spring()) { animate = true }
        }
    }
}

// MARK: - Patient Info Card
struct InfoCard: View {
    @ObservedObject var patient: Patient
    
    var body: some View {
        VStack(alignment: .leading, spacing: 16) {
            HStack(spacing: 16) {
                // Patient Avatar
                ZStack {
                    Circle()
                        .fill(LinearGradient(
                            colors: [.blue.opacity(0.3), .purple.opacity(0.3)],
                            startPoint: .topLeading,
                            endPoint: .bottomTrailing
                        ))
                        .frame(width: 60, height: 60)
                    
                    if let photoData = patient.photoData as? Data,
                       let uiImage = UIImage(data: photoData) {
                        Image(uiImage: uiImage)
                            .resizable()
                            .scaledToFill()
                            .frame(width: 60, height: 60)
                            .clipShape(Circle())
                    } else {
                        Image(systemName: "person.fill")
                            .font(.title2)
                            .foregroundColor(.blue)
                    }
                }
                
                VStack(alignment: .leading, spacing: 4) {
                    Text(patient.name ?? "Patient")
                        .font(.headline)
                    
                    HStack(spacing: 12) {
                        Label("Bed \(patient.bed_number)", systemImage: "bed.double.fill")
                            .font(.caption)
                            .foregroundColor(.blue)
                        
                        if patient.age > 0 {
                            Label("\(patient.age) years", systemImage: "person.fill")
                                .font(.caption)
                                .foregroundColor(.green)
                        }
                    }
                    
                    if let doctor = patient.doctor {
                        Label("Dr. \(doctor.name ?? "Unknown")", systemImage: "stethoscope")
                            .font(.caption)
                            .foregroundColor(.purple)
                    }
                }
                
                Spacer()
            }
            
            if let admissionDate = patient.admission_date {
                Divider()
                
                HStack {
                    Image(systemName: "calendar")
                        .foregroundColor(.orange)
                    Text("Admitted: \(admissionDate, format: .dateTime.month().day().year())")
                        .font(.caption)
                        .foregroundColor(.secondary)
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
}

// MARK: - Action Card
struct ActionCard: View {
    let title: String
    let icon: String
    let color: Color
    let action: () -> Void
    
    var body: some View {
        Button(action: action) {
            VStack(spacing: 12) {
                Image(systemName: icon)
                    .font(.largeTitle)
                    .foregroundColor(.white)
                
                Text(title)
                    .font(.headline)
                    .foregroundColor(.white)
                    .multilineTextAlignment(.center)
            }
            .frame(maxWidth: .infinity, minHeight: 120)
            .background(color.gradient)
            .cornerRadius(20)
            .shadow(color: color.opacity(0.4), radius: 8, x: 0, y: 4)
        }
    }
}

// MARK: - Patient Appointments View (FIXED)
struct PatientAppointmentsView: View {
    @ObservedObject var patient: Patient
    @Binding var showingBookAppointment: Bool
    
    @Environment(\.managedObjectContext) private var context
    @State private var upcomingAppointments: [Appointment] = []
    @State private var pastAppointments: [Appointment] = []
    @State private var appointmentToCancel: Appointment?
    @State private var showingCancelAlert = false
    @State private var cancelAlertMessage = ""
    
    var body: some View {
        NavigationStack {
            List {
                Section {
                    Button {
                        showingBookAppointment = true
                    } label: {
                        Label("Book New Appointment", systemImage: "plus.circle.fill")
                            .font(.title3)
                            .fontWeight(.semibold)
                            .frame(maxWidth: .infinity)
                            .padding()
                            .background(Color.blue)
                            .foregroundColor(.white)
                            .cornerRadius(12)
                    }
                    .listRowInsets(EdgeInsets())
                    .disabled(patient.doctor == nil)
                }
                
                Section("Upcoming (\(upcomingAppointments.count))") {
                    if upcomingAppointments.isEmpty {
                        Label("No upcoming appointments", systemImage: "calendar")
                            .foregroundColor(.secondary)
                    } else {
                        ForEach(upcomingAppointments) { appointment in
                            NavigationLink {
                                EditAppointmentView(appointment: appointment)
                            } label: {
                                AppointmentCard(appointment: appointment)
                            }
                            .buttonStyle(.plain)
                            .swipeActions(edge: .trailing) {
                                if canCancel(appointment) {
                                    Button("Cancel", role: .destructive) {
                                        confirmCancel(appointment)
                                    }
                                }
                            }
                        }
                    }
                }
                
                Section("Past (\(pastAppointments.count))") {
                    if pastAppointments.isEmpty {
                        Label("No past appointments", systemImage: "clock.arrow.circlepath")
                            .foregroundColor(.secondary)
                    } else {
                        ForEach(pastAppointments) { appointment in
                            AppointmentCard(appointment: appointment)
                                .opacity(0.6)
                        }
                    }
                }
            }
            .navigationTitle("My Appointments")
            .navigationBarTitleDisplayMode(.large)
            .onAppear {
                fetchAppointments()
            }
            .refreshable {
                fetchAppointments()
            }
            .alert("Cancel Appointment?", isPresented: $showingCancelAlert) {
                Button("Cancel", role: .cancel) {}
                Button("Confirm", role: .destructive) {
                    if let apt = appointmentToCancel {
                        context.delete(apt)
                        try? context.save()
                        fetchAppointments()
                    }
                }
            } message: {
                Text(cancelAlertMessage)
            }
        }
    }
    
    // MARK: - Fetch Appointments
    private func fetchAppointments() {
        let now = Date()
        
        // Fetch upcoming
        let upcomingRequest: NSFetchRequest<Appointment> = Appointment.fetchRequest()
        upcomingRequest.predicate = NSPredicate(format: "patient == %@ AND date >= %@", patient, now as NSDate)
        upcomingRequest.sortDescriptors = [NSSortDescriptor(keyPath: \Appointment.date, ascending: true)]
        
        // Fetch past
        let pastRequest: NSFetchRequest<Appointment> = Appointment.fetchRequest()
        pastRequest.predicate = NSPredicate(format: "patient == %@ AND date < %@", patient, now as NSDate)
        pastRequest.sortDescriptors = [NSSortDescriptor(keyPath: \Appointment.date, ascending: false)]
        
        do {
            upcomingAppointments = try context.fetch(upcomingRequest)
            pastAppointments = try context.fetch(pastRequest)
            print("✅ Fetched \(upcomingAppointments.count) upcoming, \(pastAppointments.count) past appointments")
        } catch {
            print("❌ Error fetching appointments: \(error)")
            upcomingAppointments = []
            pastAppointments = []
        }
    }
    
    private func canCancel(_ appointment: Appointment) -> Bool {
        guard let date = appointment.date else { return false }
        return date.timeIntervalSinceNow / 3600 > 2
    }
    
    private func confirmCancel(_ appointment: Appointment) {
        guard let date = appointment.date,
              let doctorName = appointment.doctor?.name else { return }
        
        let formatter = DateFormatter()
        formatter.dateStyle = .long
        formatter.timeStyle = .short
        
        cancelAlertMessage = "Cancel appointment on \(formatter.string(from: date)) with Dr. \(doctorName)?"
        appointmentToCancel = appointment
        showingCancelAlert = true
    }
}

// MARK: - Appointment Card (Reusable)
struct AppointmentCard: View {
    @ObservedObject var appointment: Appointment
    
    private var timeRange: String {
        guard let start = appointment.date, let end = appointment.endDate else { return "Time not set" }
        let fmt = DateFormatter()
        fmt.timeStyle = .short
        return "\(fmt.string(from: start)) – \(fmt.string(from: end))"
    }
    
    private var isPast: Bool {
        guard let date = appointment.date else { return true }
        return date < Date()
    }
    
    private var canJoinVideo: Bool {
        return !isPast && appointment.videoRoomURL != nil
    }
    
    private func joinVideoCall() {
        guard let urlString = appointment.videoRoomURL,
              let url = URL(string: urlString) else { return }
        UIApplication.shared.open(url)
    }
    
    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            VStack(alignment: .leading, spacing: 8) {
                HStack {
                    Image(systemName: "calendar")
                        .foregroundColor(isPast ? .secondary : .blue)
                    Text(appointment.date ?? Date(), format: .dateTime.weekday().month().day())
                        .font(.headline)
                    Spacer()
                    Text(isPast ? "Completed" : "Scheduled")
                        .font(.caption)
                        .padding(6)
                        .background(isPast ? Color.gray.opacity(0.3) : Color.orange.opacity(0.2))
                        .foregroundColor(isPast ? .secondary : .orange)
                        .cornerRadius(8)
                }
                
                Text(timeRange)
                    .font(.title3)
                    .fontWeight(.semibold)
                
                if let doctor = appointment.doctor {
                    Label("Dr. \(doctor.name ?? "Unknown")", systemImage: "stethoscope")
                        .font(.subheadline)
                        .foregroundColor(.purple)
                }
                
                if let reason = appointment.reason, !reason.isEmpty {
                    Text(reason)
                        .font(.caption)
                        .foregroundColor(.secondary)
                        .italic()
                }
            }
            
            if canJoinVideo {
                Divider()
                
                Button(action: joinVideoCall) {
                    HStack {
                        Image(systemName: "video.fill")
                        Text("Join Video Call")
                        Spacer()
                        Image(systemName: "arrow.right.circle.fill")
                    }
                    .font(.subheadline.bold())
                    .foregroundColor(.white)
                    .padding()
                    .background(
                        LinearGradient(
                            colors: [.green, .green.opacity(0.8)],
                            startPoint: .leading,
                            endPoint: .trailing
                        )
                    )
                    .cornerRadius(12)
                }
                .buttonStyle(.plain)
            }
        }
        .padding(.vertical, 6)
    }
}
