// DoctorAvailabilityView.swift – SUPER SIMPLE VERSION
import SwiftUI
import CoreData

struct DoctorAvailabilityView: View {
    let doctor: Doctor
    @Environment(\.managedObjectContext) private var context
    @Environment(\.dismiss) private var dismiss
    
    @State private var startTime = Calendar.current.date(bySettingHour: 9, minute: 0, second: 0, of: Date())!
    @State private var endTime = Calendar.current.date(bySettingHour: 17, minute: 0, second: 0, of: Date())!
    @State private var availableDays: Set<Int> = [2,3,4,5,6] // Mon–Fri by default
    
    private let days = ["Sun", "Mon", "Tue", "Wed", "Thu", "Fri", "Sat"]
    
    var body: some View {
        NavigationStack {
            Form {
                Section("Daily Hours") {
                    DatePicker("From", selection: $startTime, displayedComponents: .hourAndMinute)
                    DatePicker("To", selection: $endTime, displayedComponents: .hourAndMinute)
                }
                
                Section("Available Days") {
                    ForEach(1...7, id: \.self) { day in
                        HStack {
                            Text(days[day-1])
                            Spacer()
                            if availableDays.contains(day) {
                                Image(systemName: "checkmark")
                                    .foregroundColor(.blue)
                            }
                        }
                        .contentShape(Rectangle())
                        .onTapGesture {
                            if availableDays.contains(day) {
                                availableDays.remove(day)
                            } else {
                                availableDays.insert(day)
                            }
                        }
                    }
                }
                
                Section {
                    Button("Save Availability") {
                        saveSimpleAvailability()
                    }
                    .frame(maxWidth: .infinity)
                    .fontWeight(.semibold)
                }
            }
            .navigationTitle("My Availability")
            .toolbar {
                
            }
            .onAppear {
                loadExistingAvailability()
            }
        }
    }
    
    private func loadExistingAvailability() {
        if let slots = doctor.availabilitySlots?.allObjects as? [AvailabilitySlot], !slots.isEmpty {
            availableDays = Set(slots.map { Int($0.dayOfWeek) })
            
            if let firstSlot = slots.first {
                startTime = firstSlot.startTime ?? startTime
                endTime = firstSlot.endTime ?? endTime
            }
        }
    }
    
    private func saveSimpleAvailability() {
        // Delete old slots
        if let oldSlots = doctor.availabilitySlots?.allObjects as? [AvailabilitySlot] {
            oldSlots.forEach { context.delete($0) }
        }
        
        // Create one slot per selected day
        for day in availableDays {
            let slot = AvailabilitySlot(context: context)
            slot.dayOfWeek = Int16(day)
            slot.startTime = startTime
            slot.endTime = endTime
            slot.doctor = doctor
        }
        
        try? context.save()
        dismiss()
    }
}
