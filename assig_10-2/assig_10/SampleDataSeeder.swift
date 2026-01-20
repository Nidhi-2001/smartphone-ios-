//
//  SampleDataSeeder.swift
//  assig_10
//
//  Created by Nidhi on 12/13/25.
//


//
//  SampleDataSeeder.swift
//  assig_10
//
//  Seeds sample data on first app launch
//

import Foundation
import CoreData
import UIKit

class SampleDataSeeder {
    static let shared = SampleDataSeeder()
    
    private let userDefaults = UserDefaults.standard
    private let hasSeededKey = "HasSeededSampleData"
    
    // MARK: - Main Seed Function
    func seedDataIfNeeded(context: NSManagedObjectContext) {
        // Check if already seeded
        guard !userDefaults.bool(forKey: hasSeededKey) else {
            print("ℹ️ Sample data already seeded")
            return
        }
        
        print("🌱 Seeding sample data...")
        
        // Seed in order (hospitals → departments → doctors → patients → appointments → prescriptions)
        let hospitals = seedHospitals(context: context)
        let departments = seedDepartments(context: context, hospitals: hospitals)
//        let doctors = seedDoctors(context: context, departments: departments)
//        let patients = seedPatients(context: context, doctors: doctors)
//        seedAppointments(context: context, doctors: doctors, patients: patients)
//        seedPrescriptions(context: context, doctors: doctors, patients: patients)
//        seedDoctorAvailability(context: context, doctors: doctors)
        
        // Save
        do {
            try context.save()
            userDefaults.set(true, forKey: hasSeededKey)
            print("✅ Sample data seeded successfully!")
        } catch {
            print("❌ Failed to seed data: \(error)")
        }
    }
    
    // MARK: - Reset Data (for testing)
    func resetSampleData() {
        userDefaults.set(false, forKey: hasSeededKey)
        print("🔄 Sample data reset flag cleared")
    }
    
    // MARK: - Seed Hospitals
    private func seedHospitals(context: NSManagedObjectContext) -> [Hospital] {
        let hospitalsData = [
            ("City General Hospital", "123 Main St, Boston, MA", true),
            ("Memorial Medical Center", "456 Oak Ave, Boston, MA", true),
            ("St. Mary's Hospital", "789 Pine Rd, Cambridge, MA", false),
            ("Children's Hospital", "321 Elm St, Boston, MA", true),
            ("Veterans Medical Center", "654 Maple Dr, Somerville, MA", false)
        ]
        
        var hospitals: [Hospital] = []
        
        for (index, data) in hospitalsData.enumerated() {
            let hospital = Hospital(context: context)
            hospital.id = Int64(index + 1)
            hospital.name = data.0
            hospital.address = data.1
            hospital.has_emergency = data.2
            
            // Add placeholder image URL
            hospital.image_url = "https://picsum.photos/300/300?random=\(index + 1)"
            
            hospitals.append(hospital)
            print("  ✅ Created: \(data.0)")
        }
        
        return hospitals
    }
    
    // MARK: - Seed Departments
    private func seedDepartments(context: NSManagedObjectContext, hospitals: [Hospital]) -> [Department] {
        let departmentsData = [
            ("Emergency Medicine", 50, 0), // Hospital 1
            ("Cardiology", 30, 0),
            ("Pediatrics", 40, 3), // Hospital 4
            ("Neurology", 25, 1), // Hospital 2
            ("Orthopedics", 35, 0),
            ("General Surgery", 45, 1),
            ("Internal Medicine", 40, 2), // Hospital 3
            ("Oncology", 30, 1)
        ]
        
        var departments: [Department] = []
        
        for (index, data) in departmentsData.enumerated() {
            let dept = Department(context: context)
            dept.id = Int64(index + 1)
            dept.name = data.0
            dept.total_beds = Int64(data.1)
            
            // Assign to hospital
            let hospitalIndex = data.2
            if hospitalIndex < hospitals.count {
                dept.hospital = hospitals[hospitalIndex]
                dept.hospital_id = hospitals[hospitalIndex].id
            }
            
            departments.append(dept)
            print("  ✅ Created: \(data.0)")
        }
        
        return departments
    }
    
    // MARK: - Seed Doctors
    private func seedDoctors(context: NSManagedObjectContext, departments: [Department]) -> [Doctor] {
        let doctorsData = [
            ("Sarah Johnson", "Cardiologist", 1), // Cardiology
            ("Michael Chen", "Emergency Medicine", 0), // Emergency
            ("Emily Rodriguez", "Pediatrician", 2), // Pediatrics
            ("David Kim", "Neurologist", 3), // Neurology
            ("Lisa Anderson", "Orthopedic Surgeon", 4), // Orthopedics
            ("James Wilson", "General Surgeon", 5), // Surgery
            ("Maria Garcia", "Internist", 6), // Internal Med
            ("Robert Taylor", "Oncologist", 7), // Oncology
            ("Jennifer Brown", "Cardiologist", 1),
            ("Christopher Lee", "Emergency Medicine", 0)
        ]
        
        var doctors: [Doctor] = []
        
        for (index, data) in doctorsData.enumerated() {
            let doctor = Doctor(context: context)
            doctor.id = Int64(index + 1)
            doctor.name = data.0
            doctor.specialization = data.1
            doctor.is_available = true
            
            // Assign to department
            let deptIndex = data.2
            if deptIndex < departments.count {
                doctor.departments = departments[deptIndex]
            }
            
            doctors.append(doctor)
            print("  ✅ Created: Dr. \(data.0)")
        }
        
        return doctors
    }
    
    // MARK: - Seed Patients
    private func seedPatients(context: NSManagedObjectContext, doctors: [Doctor]) -> [Patient] {
        let patientsData = [
            ("John Doe", 101, 35, "555-0101", "Jane Doe - 555-0102"),
            ("Alice Smith", 102, 28, "555-0103", "Bob Smith - 555-0104"),
            ("Robert Johnson", 103, 45, "555-0105", "Mary Johnson - 555-0106"),
            ("Emma Williams", 104, 32, "555-0107", "Tom Williams - 555-0108"),
            ("Michael Brown", 105, 56, "555-0109", "Sarah Brown - 555-0110"),
            ("Sophia Davis", 106, 41, "555-0111", "James Davis - 555-0112"),
            ("William Garcia", 107, 29, "555-0113", "Linda Garcia - 555-0114"),
            ("Olivia Martinez", 108, 38, "555-0115", "Carlos Martinez - 555-0116"),
            ("James Anderson", 109, 52, "555-0117", "Patricia Anderson - 555-0118"),
            ("Isabella Taylor", 110, 31, "555-0119", "Richard Taylor - 555-0120")
        ]
        
        let allergiesList = [
            "Penicillin",
            "Sulfa Drugs",
            "Latex • Peanuts",
            "None",
            "Shellfish • Bee Stings",
            "Dust Mites",
            "Pollen",
            "None",
            "Latex",
            "Penicillin • Sulfa Drugs"
        ]
        
        let chronicList = [
            "Diabetes",
            "None",
            "Hypertension • Diabetes",
            "Asthma",
            "Heart Disease",
            "None",
            "Thyroid Disease",
            "Arthritis",
            "COPD",
            "Hypertension"
        ]
        
        var patients: [Patient] = []
        
        for (index, data) in patientsData.enumerated() {
            let patient = Patient(context: context)
            patient.id = Int64(index + 1)
            patient.name = data.0
            patient.bed_number = Int16(data.1)
            patient.age = Int16(data.2)
            patient.phone = data.3
            patient.emergencyContact = data.4
            patient.admission_date = Date().addingTimeInterval(-Double.random(in: 86400...2592000)) // 1-30 days ago
            
            // Assign doctor (rotate through available doctors)
            if !doctors.isEmpty {
                patient.doctor = doctors[index % doctors.count]
            }
            
            // Add medical info
            if index < allergiesList.count {
                patient.allergies = allergiesList[index]
            }
            if index < chronicList.count {
                patient.chronicDiseases = chronicList[index]
            }
            
            // Add family history for some patients
            if index % 3 == 0 {
                patient.familyHistory = "Family history of diabetes and heart disease"
            }
            
            patients.append(patient)
            print("  ✅ Created: \(data.0)")
        }
        
        return patients
    }
    
    // MARK: - Seed Appointments
    private func seedAppointments(context: NSManagedObjectContext, doctors: [Doctor], patients: [Patient]) {
        let calendar = Calendar.current
        let now = Date()
        
        // Create past, present, and future appointments
        let appointmentTimes = [
            calendar.date(byAdding: .day, value: -2, to: now)!, // 2 days ago
            calendar.date(byAdding: .day, value: -1, to: now)!, // Yesterday
            calendar.date(byAdding: .hour, value: 3, to: now)!, // In 3 hours (today)
            calendar.date(byAdding: .day, value: 1, to: now)!, // Tomorrow
            calendar.date(byAdding: .day, value: 2, to: now)!, // 2 days from now
            calendar.date(byAdding: .day, value: 5, to: now)!, // 5 days from now
            // 2 weeks from now
        ]
        
        let reasons = [
            "Regular checkup",
            "Follow-up consultation",
            "Chest pain evaluation",
            "Diabetes management",
            "Post-surgery checkup",
            "Blood pressure monitoring",
            "Medication review",
            "General wellness exam"
        ]
        
        for (index, startDate) in appointmentTimes.enumerated() {
            guard index < patients.count && index < doctors.count else { break }
            
            let appointment = Appointment(context: context)
            
            // Set time to specific hour (9 AM, 10 AM, etc.)
            let hour = 9 + (index % 8)
            let appointmentStart = calendar.date(bySettingHour: hour, minute: 0, second: 0, of: startDate)!
            let appointmentEnd = calendar.date(byAdding: .hour, value: 1, to: appointmentStart)!
            
            appointment.date = appointmentStart
            appointment.endDate = appointmentEnd
            appointment.doctor = doctors[index % doctors.count]
            appointment.patient = patients[index]
            appointment.reason = reasons[index % reasons.count]
            
            // Generate unique Jitsi room
            let uniqueRoomID = UUID().uuidString
            appointment.videoRoomURL = "https://meet.jit.si/TeleMed-\(uniqueRoomID)"
            
            print("  ✅ Created appointment: \(patients[index].name ?? "") with Dr. \(doctors[index % doctors.count].name ?? "")")
        }
    }
    
    // MARK: - Seed Prescriptions
    private func seedPrescriptions(context: NSManagedObjectContext, doctors: [Doctor], patients: [Patient]) {
        let prescriptionsData = [
            ("Lisinopril", "10mg once daily", "Type: Oral\nFrequency: Once Daily\nDuration: 30 days\nNotes: Take in the morning", true),
            ("Metformin", "500mg twice daily", "Type: Oral\nFrequency: Twice Daily\nDuration: 90 days\nNotes: Take with meals", true),
            ("Atorvastatin", "20mg at bedtime", "Type: Oral\nFrequency: At Bedtime\nDuration: 30 days", true),
            ("Albuterol", "2 puffs as needed", "Type: Inhaler\nFrequency: As Needed\nNotes: For shortness of breath", true),
            ("Omeprazole", "20mg once daily", "Type: Oral\nFrequency: Once Daily\nDuration: 14 days\nNotes: Take before breakfast", true),
            ("Amlodipine", "5mg once daily", "Type: Oral\nFrequency: Once Daily\nDuration: 30 days", true),
            ("Levothyroxine", "50mcg once daily", "Type: Oral\nFrequency: Once Daily\nDuration: 90 days\nNotes: Take on empty stomach", true),
            ("Ibuprofen", "400mg as needed", "Type: Oral\nFrequency: As Needed\nDuration: 7 days\nNotes: Take with food. Max 3 times daily", false),
            ("Amoxicillin", "500mg three times daily", "Type: Oral\nFrequency: Three Times Daily\nDuration: 10 days\nNotes: Complete full course", false),
            ("Gabapentin", "300mg at bedtime", "Type: Oral\nFrequency: At Bedtime\nDuration: 30 days", true)
        ]
        
        for (index, data) in prescriptionsData.enumerated() {
            guard index < patients.count && index < doctors.count else { break }
            
            let prescription = Prescription(context: context)
            prescription.medicine = data.0
            prescription.dosage = data.1
            prescription.notes = data.2
            prescription.isActive = data.3
            prescription.date = Date().addingTimeInterval(-Double.random(in: 86400...1209600)) // 1-14 days ago
            
            if !data.3 {
                // Completed prescription
                prescription.completedDate = Date().addingTimeInterval(-Double.random(in: 0...86400)) // Completed recently
            }
            
            prescription.patient = patients[index]
            prescription.doctor = patients[index].doctor
            
            print("  ✅ Created prescription: \(data.0) for \(patients[index].name ?? "")")
        }
    }
    
    // MARK: - Seed Doctor Availability
    private func seedDoctorAvailability(context: NSManagedObjectContext, doctors: [Doctor]) {
        // Set availability for all doctors (Mon-Fri, 9 AM - 5 PM)
        for doctor in doctors {
            // Monday through Friday
            for dayOfWeek in 2...6 {
                let slot = AvailabilitySlot(context: context)
                slot.dayOfWeek = Int16(dayOfWeek)
                
                // Set time to 9 AM
                let calendar = Calendar.current
                slot.startTime = calendar.date(bySettingHour: 9, minute: 0, second: 0, of: Date())!
                
                // Set time to 5 PM
                slot.endTime = calendar.date(bySettingHour: 17, minute: 0, second: 0, of: Date())!
                
                slot.doctor = doctor
            }
        }
        
        print("  ✅ Set availability for \(doctors.count) doctors (Mon-Fri, 9 AM - 5 PM)")
    }
}

// MARK: - Extended Seeder with More Realistic Data
extension SampleDataSeeder {
    
    // MARK: - Add Patient Medical Details
    func addPatientMedicalDetails(to patient: Patient, index: Int) {
        let surgeriesOptions = [
            "Appendectomy",
            "None",
            "C-Section",
            "Knee Replacement",
            "None",
            "Gallbladder Removal",
            "Hernia Repair",
            "None",
            "Tonsillectomy",
            "None"
        ]
        
        if index < surgeriesOptions.count {
            patient.surgeries = surgeriesOptions[index]
        }
        
        // Add notes for some patients
        let notesOptions = [
            "Patient is recovering well. Continue current medications.",
            "Monitor blood pressure daily. Return if symptoms worsen.",
            "Good progress. Reduced medication dosage.",
            nil,
            "Patient reports feeling better. Continue treatment plan.",
            nil,
            "Chronic condition stable. No changes needed.",
            nil,
            "New symptoms reported. Ordered additional tests.",
            nil
        ]
        
        if index < notesOptions.count {
            patient.notes = notesOptions[index]
        }
    }
}
