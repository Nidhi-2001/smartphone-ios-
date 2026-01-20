//
//  PrescriptionType.swift
//  assig_10
//
//  Created by Nidhi on 12/12/25.
//


//
//  PrescriptionSharedComponents.swift
//  assig_10
//
//  Shared components for AddPrescriptionView and EditPrescriptionView
//

import SwiftUI

// MARK: - Shared Enums

enum PrescriptionType: String, CaseIterable {
    case oral = "Oral"
    case injection = "Injection"
    case topical = "Topical"
    case drops = "Drops"
    case inhaler = "Inhaler"
    
    var icon: String {
        switch self {
        case .oral: return "pills.fill"
        case .injection: return "cross.vial.fill"
        case .topical: return "bandage.fill"
        case .drops: return "drop.fill"
        case .inhaler: return "lungs.fill"
        }
    }
}

enum PrescriptionField: Hashable {
    case medicine, dosage, duration, notes
}

// MARK: - Form Field Component

struct PrescriptionFormField: View {
    let icon: String
    let placeholder: String
    @Binding var text: String
    var focusedField: FocusState<PrescriptionField?>.Binding
    let field: PrescriptionField
    
    var body: some View {
        HStack(spacing: 12) {
            Image(systemName: icon)
                .foregroundColor(.blue)
                .frame(width: 24)
            
            TextField(placeholder, text: $text)
                .focused(focusedField, equals: field)
        }
        .padding()
        .background(Color(.systemGray6))
        .cornerRadius(12)
        .overlay(
            RoundedRectangle(cornerRadius: 12)
                .stroke(focusedField.wrappedValue == field ? Color.blue : Color.clear, lineWidth: 2)
        )
    }
}

// MARK: - Prescription Type Button

struct PrescriptionTypeButton: View {
    let type: PrescriptionType
    let isSelected: Bool
    let action: () -> Void
    
    var body: some View {
        Button(action: action) {
            VStack(spacing: 8) {
                Image(systemName: type.icon)
                    .font(.title2)
                    .foregroundColor(isSelected ? .white : .blue)
                
                Text(type.rawValue)
                    .font(.caption)
                    .fontWeight(.medium)
                    .foregroundColor(isSelected ? .white : .primary)
            }
            .frame(width: 80, height: 80)
            .background(
                RoundedRectangle(cornerRadius: 12, style: .continuous)
                    .fill(isSelected ?
                          LinearGradient(colors: [.blue, .purple], startPoint: .topLeading, endPoint: .bottomTrailing) :
                          LinearGradient(colors: [Color(.systemGray6), Color(.systemGray5)], startPoint: .topLeading, endPoint: .bottomTrailing)
                    )
            )
            .overlay(
                RoundedRectangle(cornerRadius: 12, style: .continuous)
                    .stroke(isSelected ? Color.white.opacity(0.3) : Color.clear, lineWidth: 2)
            )
            .shadow(color: isSelected ? .blue.opacity(0.3) : .clear, radius: 8, x: 0, y: 4)
        }
    }
}

// MARK: - Quick Duration Button

struct QuickDurationButton: View {
    let text: String
    let action: () -> Void
    
    var body: some View {
        Button(action: action) {
            Text(text)
                .font(.caption)
                .fontWeight(.medium)
                .foregroundColor(.blue)
                .padding(.horizontal, 12)
                .padding(.vertical, 8)
                .background(Color.blue.opacity(0.1))
                .cornerRadius(8)
        }
    }
}

// MARK: - Shared Constants

struct PrescriptionConstants {
    static let frequencies = [
        "Once Daily",
        "Twice Daily",
        "Three Times Daily",
        "Four Times Daily",
        "Every 4 Hours",
        "Every 6 Hours",
        "Every 8 Hours",
        "Every 12 Hours",
        "As Needed",
        "Before Meals",
        "After Meals",
        "At Bedtime"
    ]
}