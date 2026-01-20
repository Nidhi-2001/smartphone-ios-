//
//  PatientProfileView.swift
//  Enhanced with complete data display
//

import SwiftUI
import PhotosUI
import CoreData

struct PatientProfileView: View {
    @ObservedObject var patient: Patient
    let onLogout: () -> Void
    
    @Environment(\.managedObjectContext) private var context
    
    @State private var selectedPhoto: PhotosPickerItem?
    @State private var profileImage: Image?
    @State private var showingEditMode = false
    @State private var showingLogoutAlert = false
    
    private var displayName: String {
        patient.name ?? "Patient"
    }
    
    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(spacing: 28) {
                    profileHeader
                    quickInfoSection
                    medicalInfoSection
                    logoutButton
                    
                    // Debug Section (Remove in production)
                    if ProcessInfo.processInfo.environment["DEBUG"] != nil {
                        debugSection
                    }
                    
                    Spacer(minLength: 60)
                }
                .padding(.vertical, 8)
            }
            .background(Color(.systemGroupedBackground))
            .navigationTitle("My Profile")
            .navigationBarTitleDisplayMode(.large)
            .toolbar { editButton }
            .sheet(isPresented: $showingEditMode) {
                PatientEditView(patient: patient)
            }
            .task(id: selectedPhoto) { await loadSelectedPhoto() }
            .onAppear { loadCurrentPhoto() }
            .alert("Logout", isPresented: $showingLogoutAlert) {
                Button("Cancel", role: .cancel) {}
                Button("Logout", role: .destructive) { onLogout() }
            }
        }
    }
    
    // MARK: - Profile Header
    private var profileHeader: some View {
        VStack(spacing: 20) {
            ZStack(alignment: .bottomTrailing) {
                profileImageView
                photoPickerButton
            }
            
            VStack(spacing: 8) {
                Text(displayName)
                    .font(.largeTitle.bold())
                
                Text("Bed \(patient.bed_number)")
                    .font(.title3)
                    .fontWeight(.medium)
                    .foregroundColor(.secondary)
                    .padding(.horizontal, 16)
                    .padding(.vertical, 8)
                    .background(.ultraThinMaterial, in: RoundedRectangle(cornerRadius: 12))
            }
        }
        .padding(.top, 12)
    }
    
    private var profileImageView: some View {
        Group {
            if let image = profileImage {
                image
                    .resizable()
                    .scaledToFill()
            } else if let data = patient.photoData as? Data, let uiImage = UIImage(data: data) {
                Image(uiImage: uiImage)
                    .resizable()
                    .scaledToFill()
            } else {
                Circle()
                    .fill(LinearGradient(colors: [Color.indigo, Color.purple], startPoint: .topLeading, endPoint: .bottomTrailing))
                    .overlay(Image(systemName: "person.fill").font(.system(size: 50, weight: .light)).foregroundColor(.white))
            }
        }
        .frame(width: 120, height: 120)
        .clipShape(Circle())
        .overlay(Circle().stroke(Color(.systemGray5), lineWidth: 4))
        .shadow(color: .blue.opacity(0.3), radius: 12, x: 0, y: 6)
    }
    
    private var photoPickerButton: some View {
        PhotosPicker(selection: $selectedPhoto, matching: .images) {
            Circle()
                .fill(.ultraThinMaterial)
                .frame(width: 40, height: 40)
                .overlay(Image(systemName: "camera.fill").font(.system(size: 18, weight: .medium)).foregroundColor(.blue))
                .shadow(color: .black.opacity(0.2), radius: 6)
        }
        .offset(x: 6, y: 6)
    }
    
    // MARK: - Quick Info
    private var quickInfoSection: some View {
        VStack(spacing: 16) {
            LazyVGrid(columns: [GridItem(.flexible()), GridItem(.flexible())], spacing: 16) {
                GlassInfoCard(icon: "calendar", iconColor: .orange, title: "Age",
                             value: patient.age > 0 ? "\(patient.age) years" : "Not set")
                
                // Fixed: Explicitly handle the optional action parameter
                if let phone = patient.phone, !phone.isEmpty {
                    GlassInfoCard(icon: "phone.fill", iconColor: .green, title: "Phone",
                                 value: phone, action: callPatient)
                } else {
                    GlassInfoCard(icon: "phone.fill", iconColor: .green, title: "Phone",
                                 value: "Not set")
                }
            }
            
            if let emergency = patient.emergencyContact, !emergency.isEmpty {
                GlassInfoCard(icon: "exclamationmark.shield.fill", iconColor: .red,
                             title: "Emergency Contact", value: emergency, fullWidth: true)
            }
            
            if let admissionDate = patient.admission_date {
                GlassInfoCard(icon: "calendar.badge.clock", iconColor: .blue,
                             title: "Admitted",
                             value: admissionDate.formatted(date: .abbreviated, time: .omitted),
                             fullWidth: true)
            }
            
            if let doctor = patient.doctor {
                GlassInfoCard(icon: "stethoscope", iconColor: .purple,
                             title: "My Doctor",
                             value: "Dr. \(doctor.name ?? "Unknown")",
                             fullWidth: true)
            }
        }
        .padding(.horizontal)
    }
    
    // MARK: - Medical Info
    private var medicalInfoSection: some View {
        VStack(spacing: 20) {
            PremiumSection(title: "Allergies", icon: "cross.case.fill", color: .red) {
                if allergiesArray.isEmpty {
                    EmptyStateText("No known allergies")
                } else {
                    FlowLayout(spacing: 10) {
                        ForEach(allergiesArray, id: \.self) { PremiumTag(text: $0, color: .red) }
                    }
                }
            }
            
            PremiumSection(title: "Chronic Conditions", icon: "heart.text.square.fill", color: .purple) {
                if chronicArray.isEmpty { EmptyStateText("None reported") }
                else { FlowLayout(spacing: 10) { ForEach(chronicArray, id: \.self) { PremiumTag(text: $0, color: .purple) } } }
            }
            
            PremiumSection(title: "Past Surgeries", icon: "cross.fill", color: .blue) {
                if surgeriesArray.isEmpty { EmptyStateText("None reported") }
                else { FlowLayout(spacing: 10) { ForEach(surgeriesArray, id: \.self) { PremiumTag(text: $0, color: .blue) } } }
            }
            
            if let familyHistory = patient.familyHistory, !familyHistory.isEmpty {
                PremiumSection(title: "Family History", icon: "person.3.fill", color: .teal) {
                    Text(familyHistory)
                        .font(.subheadline)
                        .foregroundColor(.secondary)
                        .frame(maxWidth: .infinity, alignment: .leading)
                }
            }
        }
        .padding(.horizontal)
    }
    
    // MARK: - Debug Section
    private var debugSection: some View {
        VStack(alignment: .leading, spacing: 8) {
            Text("Debug Info")
                .font(.headline)
            
            Group {
                Text("Name: \(patient.name ?? "nil")")
                Text("UID: \(patient.firebaseUID ?? "nil")")
                Text("ID: \(patient.id)")
                Text("Age: \(patient.age)")
                Text("Bed: \(patient.bed_number)")
                Text("Phone: \(patient.phone ?? "nil")")
                Text("Doctor: \(patient.doctor?.name ?? "nil")")
            }
            .font(.caption)
            .foregroundColor(.secondary)
        }
        .padding()
        .background(Color.yellow.opacity(0.1))
        .cornerRadius(12)
        .padding(.horizontal)
    }
    
    // MARK: - Logout Button
    private var logoutButton: some View {
        Button {
            showingLogoutAlert = true
        } label: {
            Label("Logout", systemImage: "rectangle.portrait.and.arrow.right")
                .font(.system(size: 18, weight: .semibold))
                .frame(maxWidth: .infinity)
                .padding(.vertical, 18)
                .background(LinearGradient(colors: [Color.red.opacity(0.9), Color.red], startPoint: .top, endPoint: .bottom))
                .foregroundColor(.white)
                .cornerRadius(16)
        }
        .padding(.horizontal)
    }
    
    private var editButton: some ToolbarContent {
        ToolbarItem(placement: .navigationBarTrailing) {
            Button { showingEditMode.toggle() } label: {
                Image(systemName: "pencil")
                    .font(.title2)
                    .foregroundColor(.blue)
            }
        }
    }
    
    // MARK: - Helpers
    private var allergiesArray: [String] {
        parseArray(patient.allergies)
    }
    
    private var chronicArray: [String] {
        parseArray(patient.chronicDiseases)
    }
    
    private var surgeriesArray: [String] {
        parseArray(patient.surgeries)
    }
    
    private func parseArray(_ text: String?) -> [String] {
        guard let text = text, !text.isEmpty else { return [] }
        return text.components(separatedBy: "â€¢")
            .map { $0.trimmingCharacters(in: .whitespacesAndNewlines) }
            .filter { !$0.isEmpty && $0.lowercased() != "none" }
    }
    
    private func callPatient() {
        guard let phone = patient.phone,
              let url = URL(string: "tel://\(phone.filter { $0.isNumber })") else { return }
        UIApplication.shared.open(url)
    }
    
    private func loadSelectedPhoto() async {
        guard let item = selectedPhoto else { return }
        if let data = try? await item.loadTransferable(type: Data.self) {
            patient.photoData = data as NSData as Data
            if let uiImage = UIImage(data: data) {
                profileImage = Image(uiImage: uiImage)
            }
            try? context.save()
        }
    }
    
    private func loadCurrentPhoto() {
        if let data = patient.photoData as? Data, let uiImage = UIImage(data: data) {
            profileImage = Image(uiImage: uiImage)
        }
    }
}


// MARK: - Reusable Components (All included!)

struct GlassInfoCard: View {
    let icon: String
    let iconColor: Color
    let title: String
    let value: String
    var fullWidth = false
    var action: (() -> Void)? = nil

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack {
                Image(systemName: icon)
                    .font(.title2)
                    .foregroundColor(iconColor)
                    .frame(width: 32)
                Spacer()
                if let action = action {
                    Button(action: action) {
                        Image(systemName: "phone.fill")
                            .font(.title2)
                            .foregroundColor(.white)
                            .frame(width: 44, height: 44)
                            .background(Circle().fill(.green))
                    }
                }
            }
            VStack(alignment: .leading, spacing: 6) {
                Text(title)
                    .font(.caption)
                    .fontWeight(.medium)
                    .textCase(.uppercase)
                    .foregroundColor(.secondary)
                Text(value)
                    .font(.system(size: 17, weight: .semibold))
            }
        }
        .padding(18)
        .frame(maxWidth: fullWidth ? .infinity : nil, alignment: .leading)
        .background(.regularMaterial, in: RoundedRectangle(cornerRadius: 18, style: .continuous))
        .overlay(RoundedRectangle(cornerRadius: 18, style: .continuous).strokeBorder(Color.white.opacity(0.2), lineWidth: 1))
        .shadow(color: .black.opacity(0.08), radius: 12, x: 0, y: 6)
    }
}

struct PremiumSection<Content: View>: View {
    let title: String
    let icon: String
    let color: Color
    @ViewBuilder let content: Content

    var body: some View {
        VStack(alignment: .leading, spacing: 14) {
            Label(title, systemImage: icon)
                .font(.system(size: 18, weight: .semibold))
                .foregroundColor(color)
            content
                .padding(18)
                .frame(maxWidth: .infinity, alignment: .leading)
                .background(.regularMaterial, in: RoundedRectangle(cornerRadius: 18, style: .continuous))
                .overlay(RoundedRectangle(cornerRadius: 18, style: .continuous).strokeBorder(Color.white.opacity(0.15), lineWidth: 1))
                .shadow(color: .black.opacity(0.06), radius: 10)
        }
    }
}

struct PremiumTag: View {
    let text: String
    let color: Color

    var body: some View {
        Text(text)
            .font(.caption)
            .fontWeight(.medium)
            .padding(.horizontal, 14)
            .padding(.vertical, 8)
            .background(color.opacity(0.15))
            .foregroundColor(color)
            .cornerRadius(12)
            .overlay(RoundedRectangle(cornerRadius: 12).strokeBorder(color.opacity(0.3), lineWidth: 1))
    }
}

struct EmptyStateText: View {
    let text: String
    init(_ text: String) { self.text = text }
    var body: some View {
        Text(text)
            .font(.subheadline)
            .foregroundColor(.secondary)
            .italic()
            .frame(maxWidth: .infinity, alignment: .leading)
            .padding(.vertical, 8)
    }
}

struct FlowLayout: Layout {
    var spacing: CGFloat = 8
    
    func sizeThatFits(proposal: ProposedViewSize, subviews: Subviews, cache: inout ()) -> CGSize {
        let result = FlowResult(in: proposal.replacingUnspecifiedDimensions().width, subviews: subviews, spacing: spacing)
        return result.size
    }
    
    func placeSubviews(in bounds: CGRect, proposal: ProposedViewSize, subviews: Subviews, cache: inout ()) {
        let result = FlowResult(in: bounds.width, subviews: subviews, spacing: spacing)
        for (index, subview) in subviews.enumerated() {
            subview.place(at: CGPoint(x: bounds.minX + result.positions[index].x,
                                    y: bounds.minY + result.positions[index].y),
                         proposal: .unspecified)
        }
    }
    
    private struct FlowResult {
        var size = CGSize.zero
        var positions: [CGPoint] = []
        
        init(in maxWidth: CGFloat, subviews: Subviews, spacing: CGFloat) {
            var x: CGFloat = 0
            var y: CGFloat = 0
            var lineHeight: CGFloat = 0
            
            for subview in subviews {
                let size = subview.sizeThatFits(.unspecified)
                if x + size.width > maxWidth && x > 0 {
                    x = 0
                    y += lineHeight + spacing
                    lineHeight = 0
                }
                positions.append(CGPoint(x: x, y: y))
                lineHeight = max(lineHeight, size.height)
                x += size.width + spacing
            }
            self.size = CGSize(width: maxWidth, height: y + lineHeight)
        }
    }
}

struct PremiumPrescriptionRow: View {
    let rx: Prescription
    
    var body: some View {
        HStack(spacing: 16) {
            Image(systemName: "pills.fill")
                .font(.system(size: 28))
                .foregroundStyle(LinearGradient(colors: [.cyan, .blue], startPoint: .topLeading, endPoint: .bottomTrailing))
                .frame(width: 50, height: 50)
                .background(Circle().fill(.ultraThinMaterial))
            
            VStack(alignment: .leading, spacing: 6) {
                Text(rx.medicine ?? "Unknown")
                    .font(.system(size: 17, weight: .semibold))
                if let dosage = rx.dosage {
                    Text(dosage)
                        .font(.caption)
                        .foregroundColor(.secondary)
                }
                Text(rx.date ?? Date(), format: .dateTime.month(.abbreviated).day().year())
                    .font(.caption2)
                    .foregroundColor(.secondary)
            }
            Spacer()
        }
        .padding(18)
        .background(.regularMaterial, in: RoundedRectangle(cornerRadius: 18, style: .continuous))
        .overlay(RoundedRectangle(cornerRadius: 18).strokeBorder(Color.white.opacity(0.15), lineWidth: 1))
        .shadow(color: .black.opacity(0.05), radius: 8)
    }
}

struct EmptyPrescriptionState: View {
    var body: some View {
        VStack(spacing: 16) {
            Image(systemName: "pills.circle.fill")
                .font(.system(size: 60))
                .foregroundStyle(.tertiary)
            Text("No prescriptions added yet")
                .font(.title3)
                .foregroundColor(.secondary)
            Text("Tap + to add the first one")
                .font(.subheadline)
                .foregroundColor(.secondary)
        }
        .frame(maxWidth: .infinity)
        .padding(.vertical, 40)
        .background(.ultraThinMaterial, in: RoundedRectangle(cornerRadius: 20, style: .continuous))
        .overlay(RoundedRectangle(cornerRadius: 20).strokeBorder(Color.white.opacity(0.1), lineWidth: 1))
    }
}
