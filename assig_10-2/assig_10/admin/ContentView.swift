//
//  ContentView.swift
//  assig_10
//

import SwiftUI
import CoreData
import UIKit

struct ContentView: View {
    var body: some View {
        TabView {
            HospitalsView()
                .tabItem { Label("Hospitals", systemImage: "building.2") }

            DepartmentsView()
                .tabItem { Label("Departments", systemImage: "cross.case") }

            DoctorsView()
                .tabItem { Label("Doctors", systemImage: "stethoscope") }

            PatientsView()
                .tabItem { Label("Patients", systemImage: "person.2") }
        }
        .tint(.blue)
    }
}

// MARK: - HOSPITALS


// MARK: - DEPARTMENTS

