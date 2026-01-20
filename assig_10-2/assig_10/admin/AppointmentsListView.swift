//
//  AppointmentsListView.swift
//  assig_10
//
//  Created by Nidhi on 12/7/25.
//


// AppointmentsListView.swift
import SwiftUI
import CoreData

struct AppointmentsListView: View {
    @Environment(\.managedObjectContext) private var context
    
    @FetchRequest(
        
        sortDescriptors: [NSSortDescriptor(keyPath: \Appointment.date, ascending: true)]
    ) private var appointments: FetchedResults<Appointment>
    
    @State private var selectedAppointment: Appointment?
    @State private var showingCancelAlert = false
    
    var body: some View {
        NavigationStack {
            List {
                ForEach(groupedByDate, id: \.key) { date, appts in
                    Section(header: Text(dateString(from: date))) {
                        ForEach(appts) { appointment in
                            VStack(alignment: .leading, spacing: 8) {
                                HStack {
                                    Image(systemName: "clock")
                                        .foregroundColor(.blue)
                                    Text(appointment.date ?? Date(), format: .dateTime.hour().minute())
                                        .font(.headline)
                                    Spacer()
                                    Text(appointment.status ?? "Scheduled")
                                        .font(.caption)
                                        .padding(6)
                                        .background(statusColor(for: appointment.status))
                                        .foregroundColor(.white)
                                        .cornerRadius(8)
                                }
                                
                                Text("Dr. \(appointment.doctor?.name ?? "Unknown")")
                                    .font(.subheadline)
                                    .fontWeight(.medium)
                                
                                Text(appointment.patient?.name ?? "Unknown Patient")
                                    .foregroundColor(.secondary)
                                
                                if let reason = appointment.reason, !reason.isEmpty {
                                    Text(reason)
                                        .font(.caption2)
                                        .foregroundColor(.secondary)
                                }
                            }
                            .padding(.vertical, 4)
                            .swipeActions(edge: .trailing) {
                                Button("Cancel", role: .destructive) {
                                    selectedAppointment = appointment
                                    showingCancelAlert = true
                                }
                            }
                        }
                    }
                }
            }
            .navigationTitle("All Appointments")
            .navigationBarTitleDisplayMode(.large)
            .alert("Cancel Appointment?", isPresented: $showingCancelAlert) {
                Button("No", role: .cancel) {}
                Button("Yes, Cancel", role: .destructive) {
                    if let apt = selectedAppointment {
                        context.delete(apt)
                        try? context.save()
                    }
                }
            } message: {
                Text("This appointment will be cancelled for both doctor and patient.")
            }
        }
    }
    
    private var groupedByDate: [(key: Date, value: [Appointment])] {
        let grouped = Dictionary(grouping: appointments) { appointment in
            Calendar.current.startOfDay(for: appointment.date ?? Date())
        }
        return grouped.sorted { $0.key < $1.key }
    }
    
    private func dateString(from date: Date) -> String {
        let formatter = DateFormatter()
        formatter.dateStyle = .long
        return formatter.string(from: date)
    }
    
    private func statusColor(for status: String?) -> Color {
        switch status {
        case "Completed": return .green
        case "Cancelled": return .red
        default: return .orange
        }
    }
}
