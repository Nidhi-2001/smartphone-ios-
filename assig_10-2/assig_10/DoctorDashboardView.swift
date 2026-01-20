//
//  DoctorDashboardView.swift
//  assig_10
//
//  Enhanced with matching patient UI and always-visible video join
//

import SwiftUI
import CoreData
internal import FirebaseFirestoreInternal
import FirebaseAuth

struct DoctorDashboardView: View {
    let loggedInDoctor: Doctor
    let onLogout: () -> Void
    
    @Environment(\.managedObjectContext) private var context
    @EnvironmentObject var authManager: AuthenticationManager
    
    var body: some View {
        TabView {
            DoctorHomeView(doctor: loggedInDoctor)
                .tabItem { Label("Dashboard", systemImage: "house.fill") }
            
            DoctorAppointmentsView(doctor: loggedInDoctor)
                .tabItem { Label("Appointments", systemImage: "calendar") }
            
            DoctorChatListView(doctor: loggedInDoctor)
                .tabItem { Label("Messages", systemImage: "message.fill") }
            
            DoctorAvailabilityView(doctor: loggedInDoctor)
                .tabItem { Label("Availability", systemImage: "clock.badge.checkmark") }
            
            DoctorProfileView(doctor: loggedInDoctor, onLogout: onLogout)
                .tabItem { Label("Profile", systemImage: "person.circle") }
        }
        .tint(.blue)
        .onAppear {
            UITabBar.appearance().backgroundColor = .systemBackground
        }
    }
}

// MARK: - Doctor Home Tab
// MARK: - Doctor Home Tab
struct DoctorHomeView: View {
    @ObservedObject var doctor: Doctor
    @EnvironmentObject var authManager: AuthenticationManager
    
    private var activePatients: [Patient] {
        (doctor.patients?.allObjects as? [Patient])?.filter { $0.discharge_date == nil } ?? []
    }
    
    private var displayName: String {
        if let name = doctor.name, !name.isEmpty {
            return name
        }
        return "Doctor"
    }
    
    var body: some View {
        NavigationStack {
            List {
                // Welcome Header
                Section {
                    VStack(alignment: .leading, spacing: 8) {
                        Text("Welcome Back!")
                            .font(.title3)
                            .foregroundColor(.secondary)
                        Text("Dr. \(displayName)")
                            .font(.title.bold())
                    }
                    .padding(.vertical, 8)
                }
                
                Section("My Department") {
                    if let dept = doctor.departments {
                        HStack {
                            Image(systemName: "cross.case.fill")
                                .foregroundColor(.purple)
                            VStack(alignment: .leading) {
                                Text(dept.name ?? "Unknown")
                                    .font(.headline)
                                Text(dept.hospital?.name ?? "Hospital")
                                    .font(.subheadline)
                                    .foregroundColor(.secondary)
                            }
                        }
                    }
                }
                
                Section("Active Patients (\(activePatients.count))") {
                    if activePatients.isEmpty {
                        Text("No active patients")
                            .foregroundColor(.secondary)
                    } else {
                        ForEach(activePatients) { patient in
                            NavigationLink {
                                DoctorPatientProfileView(patient: patient)
                            } label: {
                                PatientRow(patient: patient, showDischarge: true)
                            }
                        }
                    }
                }
            }
            .navigationBarTitleDisplayMode(.large)
            .refreshable {
                // Refresh doctor data
                if let uid = doctor.firebaseUID ?? authManager.user?.uid {
                    await loadDoctorData(uid: uid)
                }
            }
        }
    }
    
    // MARK: - Load Doctor Data
    private func loadDoctorData(uid: String) async {
        do {
            let snapshot = try await authManager.db.collection("users").document(uid).getDocument()
            if let data = snapshot.data(),
               let name = data["name"] as? String {
                await MainActor.run {
                    doctor.name = name
                }
            }
        } catch {
            print("Error refreshing doctor data: \(error)")
        }
    }
}

// MARK: - Doctor Appointments Tab (FIXED)
struct DoctorAppointmentsView: View {
    @ObservedObject var doctor: Doctor
    
    @Environment(\.managedObjectContext) private var context
    
    // Create FetchRequests as State instead of using init
    @State private var upcomingAppointments: [Appointment] = []
    @State private var pastAppointments: [Appointment] = []
    
    var body: some View {
        NavigationStack {
            List {
                Section("Upcoming Appointments (\(upcomingAppointments.count))") {
                    if upcomingAppointments.isEmpty {
                        Label("No upcoming appointments", systemImage: "calendar")
                            .foregroundColor(.secondary)
                    } else {
                        ForEach(upcomingAppointments) { appointment in
                            NavigationLink {
                                DoctorAppointmentDetailView(appointment: appointment)
                            } label: {
                                DoctorAppointmentCard(appointment: appointment)
                            }
                            .buttonStyle(.plain)
                        }
                    }
                }
                
                Section("Past Appointments (\(pastAppointments.count))") {
                    if pastAppointments.isEmpty {
                        Label("No past appointments", systemImage: "clock.arrow.circlepath")
                            .foregroundColor(.secondary)
                    } else {
                        ForEach(pastAppointments) { appointment in
                            DoctorAppointmentCard(appointment: appointment, isPast: true)
                        }
                    }
                }
            }
            .navigationTitle("My Schedule")
            .navigationBarTitleDisplayMode(.large)
            .onAppear {
                fetchAppointments()
            }
            .refreshable {
                fetchAppointments()
            }
        }
    }
    
    // MARK: - Fetch Appointments Manually
    private func fetchAppointments() {
        let now = Date()
        
        // Fetch upcoming appointments
        let upcomingRequest: NSFetchRequest<Appointment> = Appointment.fetchRequest()
        upcomingRequest.predicate = NSPredicate(format: "doctor == %@ AND date >= %@", doctor, now as NSDate)
        upcomingRequest.sortDescriptors = [NSSortDescriptor(keyPath: \Appointment.date, ascending: true)]
        
        // Fetch past appointments
        let pastRequest: NSFetchRequest<Appointment> = Appointment.fetchRequest()
        pastRequest.predicate = NSPredicate(format: "doctor == %@ AND date < %@", doctor, now as NSDate)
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
}

// MARK: - Enhanced Doctor Appointment Card (Matches Patient UI)
struct DoctorAppointmentCard: View {
    @ObservedObject var appointment: Appointment
    var isPast: Bool = false
    
    private var timeRange: String {
        guard let start = appointment.date, let end = appointment.endDate else { return "Time not set" }
        let fmt = DateFormatter()
        fmt.timeStyle = .short
        return "\(fmt.string(from: start)) – \(fmt.string(from: end))"
    }
    
    private var canJoinVideo: Bool {
        return !isPast
    }
    
    private func joinVideoCall() {
        if let urlString = appointment.videoRoomURL, let url = URL(string: urlString) {
            UIApplication.shared.open(url)
        }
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
                
                if let patient = appointment.patient {
                    Label("\(patient.name ?? "Unknown Patient") • Bed \(patient.bed_number)", systemImage: "person.fill")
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
                        Text("Join Video Consultation")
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
        .opacity(isPast ? 0.7 : 1.0)
        .id(appointment.objectID)
    }
}

// Note: DoctorAppointmentDetailView remains unchanged from your code

// MARK: - Enhanced Appointment Detail View
struct DoctorAppointmentDetailView: View {
    @ObservedObject var appointment: Appointment
    @Environment(\.managedObjectContext) private var context
    @State private var showingCancelAlert = false
    
    private var timeRange: String {
        guard let start = appointment.date, let end = appointment.endDate else { return "N/A" }
        return "\(start.formatted(.dateTime.hour().minute())) – \(end.formatted(.dateTime.hour().minute()))"
    }
    
    private var isPast: Bool {
        guard let date = appointment.date else { return true }
        return date < Date()
    }
    
    // Always show for testing
    private var canJoinVideo: Bool {
        return !isPast
    }
    
    private func joinVideoCall() {
        if let urlString = appointment.videoRoomURL, let url = URL(string: urlString) {
            UIApplication.shared.open(url)
        }
    }
    
    var body: some View {
        ScrollView {
            VStack(spacing: 24) {
                // Patient Info Card
                patientInfoCard
                
                // Appointment Details Card
                appointmentDetailsCard
                
                // Video Room Card
                videoRoomCard
                
                // Actions
                if !isPast {
                    actionButtons
                }
                
                Spacer(minLength: 20)
            }
            .padding()
        }
        .background(
            LinearGradient(
                colors: [Color(.systemBackground), Color(.systemGroupedBackground)],
                startPoint: .top,
                endPoint: .bottom
            )
            .ignoresSafeArea()
        )
        .navigationTitle("Appointment Details")
        .navigationBarTitleDisplayMode(.large)
        .alert("Cancel Appointment?", isPresented: $showingCancelAlert) {
            Button("No", role: .cancel) { }
            Button("Yes, Cancel", role: .destructive) {
                cancelAppointment()
            }
        } message: {
            Text("This will cancel the appointment for both you and the patient.")
        }
    }
    
    // MARK: - Patient Info Card
    private var patientInfoCard: some View {
        HStack(spacing: 16) {
            ZStack {
                Circle()
                    .fill(LinearGradient(
                        colors: [.purple.opacity(0.3), .blue.opacity(0.3)],
                        startPoint: .topLeading,
                        endPoint: .bottomTrailing
                    ))
                    .frame(width: 70, height: 70)
                
                if let photoData = appointment.patient?.photoData as? Data,
                   let uiImage = UIImage(data: photoData) {
                    Image(uiImage: uiImage)
                        .resizable()
                        .scaledToFill()
                        .frame(width: 70, height: 70)
                        .clipShape(Circle())
                } else {
                    Image(systemName: "person.fill")
                        .font(.title)
                        .foregroundColor(.purple)
                }
            }
            
            VStack(alignment: .leading, spacing: 6) {
                Text("Patient")
                    .font(.caption)
                    .foregroundColor(.secondary)
                
                Text(appointment.patient?.name ?? "Unknown")
                    .font(.title3.bold())
                
                HStack(spacing: 12) {
                    Label("Bed \(appointment.patient?.bed_number ?? 0)", systemImage: "bed.double.fill")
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
    
    // MARK: - Appointment Details Card
    private var appointmentDetailsCard: some View {
        VStack(alignment: .leading, spacing: 16) {
            Label("Appointment Details", systemImage: "calendar")
                .font(.headline)
                .foregroundColor(.primary)
            
            VStack(spacing: 12) {
                // Date
                HStack {
                    Image(systemName: "calendar")
                        .foregroundColor(.blue)
                        .frame(width: 24)
                    
                    VStack(alignment: .leading, spacing: 2) {
                        Text("Date")
                            .font(.caption)
                            .foregroundColor(.secondary)
                        Text(appointment.date ?? Date(), format: .dateTime.weekday(.wide).month(.wide).day().year())
                            .font(.subheadline.bold())
                    }
                    
                    Spacer()
                }
                
                // Time
                HStack {
                    Image(systemName: "clock.fill")
                        .foregroundColor(.orange)
                        .frame(width: 24)
                    
                    VStack(alignment: .leading, spacing: 2) {
                        Text("Time")
                            .font(.caption)
                            .foregroundColor(.secondary)
                        Text(timeRange)
                            .font(.subheadline.bold())
                    }
                    
                    Spacer()
                }
                
                // Reason
                if let reason = appointment.reason, !reason.isEmpty {
                    HStack(alignment: .top) {
                        Image(systemName: "text.bubble")
                            .foregroundColor(.green)
                            .frame(width: 24)
                        
                        VStack(alignment: .leading, spacing: 2) {
                            Text("Reason")
                                .font(.caption)
                                .foregroundColor(.secondary)
                            Text(reason)
                                .font(.subheadline)
                        }
                        
                        Spacer()
                    }
                }
            }
            .padding()
            .background(Color(.systemGray6).opacity(0.5))
            .cornerRadius(12)
        }
        .padding()
        .background(.ultraThinMaterial, in: RoundedRectangle(cornerRadius: 16, style: .continuous))
        .overlay(
            RoundedRectangle(cornerRadius: 16, style: .continuous)
                .stroke(Color.white.opacity(0.2), lineWidth: 1)
        )
        .shadow(color: .black.opacity(0.05), radius: 8, x: 0, y: 4)
    }
    
    // MARK: - Video Room Card (MATCHES PATIENT UI)
    private var videoRoomCard: some View {
        VStack(alignment: .leading, spacing: 16) {
            Label("Video Consultation", systemImage: "video.fill")
                .font(.headline)
                .foregroundColor(.primary)
            
            if let videoURL = appointment.videoRoomURL {
                VStack(spacing: 12) {
                    // Room status
                    HStack {
                        Image(systemName: "video.circle.fill")
                            .foregroundColor(.green)
                        Text("Video Room Ready")
                            .font(.subheadline.bold())
                            .foregroundColor(.green)
                        Spacer()
                    }
                    
                    // Room ID display
                    VStack(alignment: .leading, spacing: 8) {
                        Text("Room Link")
                            .font(.caption)
                            .foregroundColor(.secondary)
                        
                        HStack {
                            Text(extractRoomName(from: videoURL))
                                .font(.caption.monospaced())
                                .foregroundColor(.blue)
                                .lineLimit(1)
                            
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
                                .padding(.horizontal, 12)
                                .padding(.vertical, 6)
                                .background(Color.blue.opacity(0.1))
                                .cornerRadius(8)
                            }
                        }
                        .padding(12)
                        .background(Color(.systemGray6))
                        .cornerRadius(8)
                    }
                    
                    // Join Button - SAME AS PATIENT VIEW
                    if canJoinVideo {
                        Button(action: joinVideoCall) {
                            HStack {
                                Image(systemName: "video.fill")
                                Text("Join Video Consultation")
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
                    }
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
    
    // MARK: - Action Buttons
    private var actionButtons: some View {
        VStack(spacing: 12) {
            Button {
                showingCancelAlert = true
            } label: {
                HStack(spacing: 12) {
                    Image(systemName: "xmark.circle.fill")
                        .font(.title3)
                    
                    Text("Cancel Appointment")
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
                .shadow(color: .red.opacity(0.3), radius: 8, x: 0, y: 4)
            }
        }
    }
    
    private func cancelAppointment() {
        context.delete(appointment)
        try? context.save()
    }
    
    private func extractRoomName(from url: String) -> String {
        if let lastComponent = url.components(separatedBy: "/").last {
            return lastComponent
        }
        return "Room"
    }
}

// MARK: - Patient Row
struct PatientRow: View {
    @ObservedObject var patient: Patient
    let showDischarge: Bool
    
    var body: some View {
        HStack {
            VStack(alignment: .leading) {
                Text(patient.name ?? "Unknown")
                    .font(.headline)
                Text("Bed \(patient.bed_number)")
                    .font(.subheadline)
                    .foregroundColor(.secondary)
            }
            Spacer()
            if showDischarge {
                Image(systemName: "bed.double.fill")
                    .foregroundColor(.orange)
            } else {
                Image(systemName: "checkmark.circle.fill")
                    .foregroundColor(.green)
            }
        }
    }
}
