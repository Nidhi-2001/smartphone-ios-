//
//  PatientChatListView.swift
//  assig_10
//
//  Created by Nidhi on 12/13/25.
//


//
//  PatientChatListView.swift
//  assig_10
//

import SwiftUI
import FirebaseFirestore

struct PatientChatListView: View {
    @ObservedObject var patient: Patient
    @State private var chatRoom: ChatRoom?
    @State private var isLoading = true
    
    private let db = Firestore.firestore()
    
    var body: some View {
        NavigationStack {
            Group {
                if isLoading {
                    ProgressView("Loading...")
                } else if let doctor = patient.doctor,
                          let patientUID = patient.firebaseUID,
                          let doctorUID = doctor.firebaseUID,
                          let chatRoom = chatRoom {
                    
                    List {
                        NavigationLink {
                            ChatView(
                                chatRoomId: chatRoom.id ?? "",
                                currentUserId: patientUID,
                                currentUserRole: "patient",
                                currentUserName: patient.name ?? "Patient",
                                recipientName: "Dr. \(doctor.name ?? "Doctor")"
                            )
                        } label: {
                            HStack(spacing: 16) {
                                ZStack {
                                    Circle()
                                        .fill(Color.blue.opacity(0.2))
                                        .frame(width: 60, height: 60)
                                    
                                    Image(systemName: "stethoscope")
                                        .font(.title2)
                                        .foregroundColor(.blue)
                                }
                                
                                VStack(alignment: .leading, spacing: 4) {
                                    Text("Dr. \(doctor.name ?? "Doctor")")
                                        .font(.headline)
                                    
                                    if let lastMessage = chatRoom.lastMessage {
                                        Text(lastMessage)
                                            .font(.subheadline)
                                            .foregroundColor(.secondary)
                                            .lineLimit(1)
                                    } else {
                                        Text("Start a conversation")
                                            .font(.subheadline)
                                            .foregroundColor(.secondary)
                                            .italic()
                                    }
                                }
                                
                                Spacer()
                                
                                VStack(alignment: .trailing, spacing: 4) {
                                    if let time = chatRoom.lastMessageTime {
                                        Text(time, format: .relative(presentation: .named))
                                            .font(.caption)
                                            .foregroundColor(.secondary)
                                    }
                                    
                                    if chatRoom.unreadCountPatient > 0 {
                                        Text("\(chatRoom.unreadCountPatient)")
                                            .font(.caption.bold())
                                            .foregroundColor(.white)
                                            .padding(6)
                                            .background(Circle().fill(Color.blue))
                                    }
                                }
                            }
                            .padding(.vertical, 8)
                        }
                    }
                } else {
                    ContentUnavailableView(
                        "No Doctor Assigned",
                        systemImage: "message.slash",
                        description: Text("You need an assigned doctor to send messages.")
                    )
                }
            }
            .navigationTitle("Messages")
            .navigationBarTitleDisplayMode(.large)
            .task {
                await loadOrCreateChatRoom()
            }
        }
    }
    
    private func loadOrCreateChatRoom() async {
        guard let doctor = patient.doctor,
              let patientUID = patient.firebaseUID,
              let doctorUID = doctor.firebaseUID else {
            isLoading = false
            return
        }
        
        // Create chat room ID (consistent ordering)
        let chatRoomId = [doctorUID, patientUID].sorted().joined(separator: "_")
        
        do {
            let docRef = db.collection("chats").document(chatRoomId)
            let snapshot = try await docRef.getDocument()
            
            if snapshot.exists {
                // Load existing chat room
                chatRoom = try snapshot.data(as: ChatRoom.self)
            } else {
                // Create new chat room
                let newChatRoom = ChatRoom(
                    id: chatRoomId,
                    doctorId: doctorUID,
                    doctorName: doctor.name ?? "Doctor",
                    patientId: patientUID,
                    patientName: patient.name ?? "Patient",
                    unreadCountDoctor: 0,
                    unreadCountPatient: 0
                )
                
                try docRef.setData(from: newChatRoom)
                chatRoom = newChatRoom
            }
            
            isLoading = false
        } catch {
            print("❌ Error loading chat room: \(error)")
            isLoading = false
        }
    }
}