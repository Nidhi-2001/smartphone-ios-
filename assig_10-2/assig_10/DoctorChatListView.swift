//
//  DoctorChatListView.swift
//  assig_10
//
//  Created by Nidhi on 12/13/25.
//


//
//  DoctorChatListView.swift
//  assig_10
//

import SwiftUI
import FirebaseFirestore

struct DoctorChatListView: View {
    @ObservedObject var doctor: Doctor
    @State private var chatRooms: [ChatRoom] = []
    @State private var isLoading = true
    @State private var listener: ListenerRegistration?
    
    private let db = Firestore.firestore()
    
    var body: some View {
        NavigationStack {
            Group {
                if isLoading {
                    ProgressView("Loading chats...")
                } else if chatRooms.isEmpty {
                    ContentUnavailableView(
                        "No Messages",
                        systemImage: "message",
                        description: Text("Start conversations with your patients from their profiles.")
                    )
                } else {
                    List(chatRooms) { chatRoom in
                        NavigationLink {
                            ChatView(
                                chatRoomId: chatRoom.id ?? "",
                                currentUserId: doctor.firebaseUID ?? "",
                                currentUserRole: "doctor",
                                currentUserName: doctor.name ?? "Doctor",
                                recipientName: chatRoom.patientName
                            )
                        } label: {
                            ChatRoomRow(chatRoom: chatRoom, isDoctor: true)
                        }
                    }
                }
            }
            .navigationTitle("Messages")
            .navigationBarTitleDisplayMode(.large)
            .onAppear {
                startListening()
            }
            .onDisappear {
                listener?.remove()
            }
        }
    }
    
    private func startListening() {
        guard let doctorUID = doctor.firebaseUID else {
            isLoading = false
            return
        }
        
        listener = db.collection("chats")
            .whereField("doctorId", isEqualTo: doctorUID)
            .order(by: "lastMessageTime", descending: true)
            .addSnapshotListener { snapshot, error in
                if let error = error {
                    print("❌ Error loading chats: \(error)")
                    isLoading = false
                    return
                }
                
                guard let documents = snapshot?.documents else {
                    isLoading = false
                    return
                }
                
                chatRooms = documents.compactMap { doc in
                    try? doc.data(as: ChatRoom.self)
                }
                
                isLoading = false
            }
    }
}

// MARK: - Chat Room Row


struct ChatRoomRow: View {
    let chatRoom: ChatRoom
    let isDoctor: Bool
    
    private var lastMessagePreview: String {
        guard let chatId = chatRoom.id,
              let encrypted = chatRoom.lastMessage else {
            return "No messages yet"
        }
        
        // Decrypt the last message preview
        if let decrypted = try? EncryptionManager.shared.decrypt(encryptedMessage: encrypted, chatRoomId: chatId) {
            return decrypted
        } else {
            return "[Encrypted message]"
        }
    }
    
    var body: some View {
        HStack(spacing: 16) {
            ZStack {
                Circle()
                    .fill(Color.purple.opacity(0.2))
                    .frame(width: 60, height: 60)
                
                Image(systemName: isDoctor ? "person.fill" : "stethoscope")
                    .font(.title2)
                    .foregroundColor(.purple)
            }
            
            VStack(alignment: .leading, spacing: 4) {
                HStack(spacing: 6) {
                    Text(isDoctor ? chatRoom.patientName : chatRoom.doctorName)
                        .font(.headline)
                    
                    Image(systemName: "lock.fill")
                        .font(.caption2)
                        .foregroundColor(.green)
                }
                
                Text(lastMessagePreview)
                    .font(.subheadline)
                    .foregroundColor(.secondary)
                    .lineLimit(1)
            }
            
            Spacer()
            
            VStack(alignment: .trailing, spacing: 4) {
                if let time = chatRoom.lastMessageTime {
                    Text(time, format: .relative(presentation: .named))
                        .font(.caption)
                        .foregroundColor(.secondary)
                }
                
                let unreadCount = isDoctor ? chatRoom.unreadCountDoctor : chatRoom.unreadCountPatient
                if unreadCount > 0 {
                    Text("\(unreadCount)")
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
