// DashboardView.swift – Final Clean Version with Toolbar Profile
import SwiftUI
import CoreData

struct DashboardView: View {
    var onLogout: () -> Void
    @Environment(\.managedObjectContext) private var context
    
    @FetchRequest( sortDescriptors: []) private var hospitals:   FetchedResults<Hospital>
    @FetchRequest(sortDescriptors: []) private var departments: FetchedResults<Department>
    @FetchRequest(sortDescriptors: []) private var doctors:     FetchedResults<Doctor>
    @FetchRequest(sortDescriptors: []) private var patients:    FetchedResults<Patient>
    @FetchRequest(
        sortDescriptors: [NSSortDescriptor(keyPath: \Appointment.date, ascending: true)]
    ) private var allAppointments: FetchedResults<Appointment>
    
    @State private var showingProfile = false
    
    // MARK: - Stats
    private var activePatients: Int { patients.filter { $0.discharge_date == nil }.count }
    private var admittedToday: Int {
        let cal = Calendar.current
        let today = cal.startOfDay(for: Date())
        return patients.filter {
            $0.discharge_date == nil &&
            cal.isDate($0.admission_date ?? Date(), inSameDayAs: today)
        }.count
    }
    private var totalBeds: Int { departments.reduce(0) { $0 + Int($1.total_beds) } }
    private var availableBeds: Int { totalBeds - activePatients }
    private var unavailableDoctors: Int { doctors.filter { !$0.is_available }.count }
    
    var body: some View {
        NavigationStack {
            ScrollView {
                LazyVStack(spacing: 12) {
                    NavigationLink(destination: HospitalsView()) {
                        DashboardRow(title: "Hospitals", value: "\(hospitals.count)", icon: "building.2", color: .black)
                    }
                    
                    NavigationLink(destination: DepartmentsView()) {
                        DashboardRow(title: "Departments", value: "\(departments.count)", icon: "cross.case", color: .black)
                    }
                    
                    NavigationLink(destination: DoctorsView()) {
                        DashboardRow(title: "Doctors", value: "\(doctors.count)", icon: "stethoscope", color: .black)
                    }
                    
                    NavigationLink(destination: PatientsView()) {
                        DashboardRow(title: "Active Patients", value: "\(activePatients)", icon: "person.2", color: .black)
                    }
                    
                    NavigationLink(destination: PatientsView()) {
                        DashboardRow(title: "Admitted Today", value: "\(admittedToday)", icon: "calendar.badge.plus", color: .black)
                    }
                    
                    NavigationLink(destination: DepartmentsView()) {
                        DashboardRow(title: "Available Beds", value: "\(availableBeds)/\(totalBeds)",
                                   icon: "bed.double", color: availableBeds > 20 ? .black : .black)
                    }
                    
                    NavigationLink(destination: DoctorsView()) {
                        DashboardRow(title: "Unavailable Doctors", value: "\(unavailableDoctors)",
                                   icon: "person.crop.circle.badge.xmark",
                                   color: unavailableDoctors == 0 ? .black : .black)
                    }
                    NavigationLink(destination: AppointmentsListView()) {
                        DashboardRow(
                            title: "All Appointments",
                            value: "\(allAppointments.count)",
                            icon: "calendar",
                            color: .black
                        )
                    }
                    
                }
                .padding(.vertical)
            }
            .navigationTitle("TeleMed Admin")
            .navigationBarTitleDisplayMode(.large)
            .background(Color(.systemGroupedBackground))
            .toolbar {
                // Profile Button (Left)
                ToolbarItem(placement: .navigationBarLeading) {
                    Button {
                        showingProfile = true
                    } label: {
                        Image(systemName: "person.crop.circle.fill")
                            .font(.title2)
                            .foregroundColor(.blue)
                    }
                }
            }
            .sheet(isPresented: $showingProfile) {
                AdminProfileView(onLogout: onLogout)
            }
        }
    }
}

// MARK: - Reusable Dashboard Row
struct DashboardRow: View {
    let title: String
    let value: String
    let icon: String
    let color: Color
    
    var body: some View {
        HStack {
            Image(systemName: icon)
                .font(.title2)
                .frame(width: 40)
                .foregroundColor(color)
            
            VStack(alignment: .leading, spacing: 4) {
                if value.isEmpty {
                    Text(title)
                        .font(.title2.bold())
                } else {
                    Text(value)
                        .font(.title2.bold())
                    Text(title)
                        .font(.subheadline)
                        .foregroundColor(.secondary)
                }
            }
            Spacer()
            Image(systemName: "chevron.right")
                .foregroundColor(.secondary)
                .font(.caption)
        }
        .padding()
        .background(Color(.secondarySystemGroupedBackground))
        .cornerRadius(16)
        .shadow(color: .black.opacity(0.05), radius: 5, y: 2)
        .padding(.horizontal)
    }
}
