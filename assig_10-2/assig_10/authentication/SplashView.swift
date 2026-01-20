//
//  SplashView.swift
//  assig_10
//
//  Created by Nidhi on 12/7/25.
//


// SplashView.swift
import SwiftUI

struct SplashView: View {
    @State private var isActive = false
    @State private var opacity = 0.5
    @State private var scale: CGFloat = 0.8

    var body: some View {
        if isActive {
            RootView() // Your login → main app flow
        } else {
            ZStack {
                Color.blue.opacity(0.9).ignoresSafeArea()
                
                VStack(spacing: 20) {
                    Image("AppIcon") // We'll set this next
                        .resizable()
                        .scaledToFit()
                        .frame(width: 120, height: 120)
                        .clipShape(RoundedRectangle(cornerRadius: 25))
                        .shadow(radius: 10)
                        .scaleEffect(scale)
                    
                    Text("TeleMed Admin")
                        .font(.largeTitle)
                        .fontWeight(.bold)
                        .foregroundColor(.white)
                    
                    Text("Telemedicine Management System")
                        .font(.title3)
                        .foregroundColor(.white.opacity(0.9))
                }
                .opacity(opacity)
            }
            .onAppear {
                withAnimation(.easeIn(duration: 1.2)) {
                    opacity = 1.0
                    scale = 1.0
                }
                DispatchQueue.main.asyncAfter(deadline: .now() + 2.0) {
                    withAnimation {
                        isActive = true
                    }
                }
            }
        }
    }
}
