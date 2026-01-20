// MainTabView.swift
import SwiftUI

struct MainTabView: View {
    var onLogout: () -> Void
    
    var body: some View {
        TabView {
            DashboardView(onLogout: onLogout)   // ← Pass it here
                .tabItem {
                    Label("Dashboard", systemImage: "house.fill")
                }
        }
        .tint(.blue)
    }
}
