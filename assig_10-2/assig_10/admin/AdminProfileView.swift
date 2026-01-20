//
//  AdminProfileView.swift
//  assig_10
//
//  Created by Nidhi on 12/7/25.
//


// AdminProfileView.swift
import SwiftUI
import CoreData

struct AdminProfileView: View {
    @Environment(\.managedObjectContext) private var context
    let onLogout: () -> Void
    
    @FetchRequest(sortDescriptors: []) private var hospitals:   FetchedResults<Hospital>
    @FetchRequest(sortDescriptors: []) private var departments: FetchedResults<Department>
    @FetchRequest(sortDescriptors: []) private var doctors:     FetchedResults<Doctor>
    @FetchRequest(sortDescriptors: []) private var patients:    FetchedResults<Patient>
    
    @State private var showingLogoutAlert = false
    
    private var activePatients: Int { patients.filter { $0.discharge_date == nil }.count }
    private var totalBeds: Int { departments.reduce(0) { $0 + Int($1.total_beds) } }
    private var availableBeds: Int { totalBeds - activePatients }
    
    var body: some View {
        NavigationStack {
            Form {
                Section("Administrator") {
                    HStack {
                        Image(systemName: "person.crop.circle.fill")
                            .font(.system(size: 70))
                            .foregroundColor(.black)
                        
                        VStack(alignment: .leading, spacing: 8) {
                            Text("Admin")
                                .font(.title.bold())
                            Text("Full System Access")
                                .foregroundColor(.secondary)
                        }
                    }
                    .padding(.vertical)
                }
                
                Section("System Overview") {
                    Label("\(hospitals.count) Hospitals", systemImage: "building.2")
                    Label("\(departments.count) Departments", systemImage: "cross.case")
                    Label("\(doctors.count) Doctors", systemImage: "stethoscope")
                    Label("\(patients.count) Total Patients", systemImage: "person.3")
                    Label("\(activePatients) Active Patients", systemImage: "bed.double.fill")
                        .foregroundColor(.black)
                    Label("\(availableBeds)/\(totalBeds) Beds Available", systemImage: "bed.double")
                        .foregroundColor(availableBeds > 20 ? .black : .black)
                }
                
                Section {
                    Button("Logout") {
                        showingLogoutAlert = true
                    }
                    .foregroundColor(.red)
                    .frame(maxWidth: .infinity)
                }
            }
            .navigationTitle("Admin Profile")
            .alert("Logout",  // â† Standard iOS alert matching the screenshot
                   isPresented: $showingLogoutAlert) {
                Button("Cancel", role: .cancel) {}
                Button("Logout", role: .destructive) {
                    onLogout()
                }
            } message: {
                Text("Are you sure you want to log out?")
            }
        }
    }
}
