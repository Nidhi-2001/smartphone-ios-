//
//  DashboardButton.swift
//  assig_10
//
//  Created by Nidhi on 12/7/25.
//

import SwiftUI


struct DashboardButton: View {
    let title: String
    let icon: String
    let color: Color
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            VStack(spacing: 12) {
                Image(systemName: icon)
                    .font(.system(size: 32))
                    .foregroundColor(.white)
                Text(title)
                    .font(.headline)
                    .foregroundColor(.white)
            }
            .frame(height: 100)
            .frame(maxWidth: .infinity)
            .background(color.gradient)
            .cornerRadius(16)
            .shadow(radius: 6)
        }
    }
}
