//
//  ChatViewModel.swift
//  assig_10
//
//  Manages chat functionality with encryption
//

import Foundation
import FirebaseFirestore
import Combine

@MainActor
class ChatViewModel: ObservableObject {
    @Published var messages: [Message] = []
    @Published var isLoading = false
    @Published var errorMessage: String?
    
    private let db = Firestore.firestore()
    private var messagesListener: ListenerRegistration?
    
    let chatRoomId: String
    let currentUserId: String
    let currentUserRole: String
    
    init(chatRoomId: String, currentUserId: String, currentUserRole: String) {
        self.chatRoomId = chatRoomId
        self.currentUserId = currentUserId
        self.currentUserRole = currentUserRole
    }
    
    // MARK: - Load Messages
    func startListening() {
        print("🔵 Starting encrypted chat in room: \(chatRoomId)")
        
        messagesListener = db.collection("chats")
            .document(chatRoomId)
            .collection("messages")
            .order(by: "timestamp", descending: false)
            .addSnapshotListener { [weak self] snapshot, error in
                guard let self = self else { return }
                
                if let error = error {
                    print("❌ Error listening to messages: \(error)")
                    Task { @MainActor in
                        self.errorMessage = error.localizedDescription
                    }
                    return
                }
                
                guard let documents = snapshot?.documents else {
                    print("⚠️ No messages found")
                    return
                }
                
                Task { @MainActor in
                    self.messages = documents.compactMap { doc -> Message? in
                        guard var message = try? doc.data(as: Message.self) else { return nil }
                        
                        // Decrypt the message
                        message.decryptedText = message.decrypt(chatRoomId: self.chatRoomId)
                        return message
                    }
                    
                    print("✅ Loaded & decrypted \(self.messages.count) messages")
                    
                    // Mark messages as read
                    await self.markMessagesAsRead()
                }
            }
    }
    
    func stopListening() {
        messagesListener?.remove()
        messagesListener = nil
    }
    
    // MARK: - Send Encrypted Message
    func sendMessage(text: String, senderName: String) async {
        guard !text.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty else { return }
        
        let plainText = text.trimmingCharacters(in: .whitespacesAndNewlines)
        
        do {
            // Create encrypted message
            let message = try Message.create(
                plainText: plainText,
                senderId: currentUserId,
                senderName: senderName,
                senderRole: currentUserRole,
                chatRoomId: chatRoomId
            )
            
            print("🔒 Encrypting message: '\(plainText)'")
            print("🔐 Encrypted to: '\(message.encryptedText.prefix(20))...'")
            
            // Add encrypted message to Firestore
            let messageRef = try db.collection("chats")
                .document(chatRoomId)
                .collection("messages")
                .addDocument(from: message)
            
            print("✅ Encrypted message sent: \(messageRef.documentID)")
            
            // Encrypt last message for chat room preview
            let encryptedPreview = try EncryptionManager.shared.encrypt(message: plainText, chatRoomId: chatRoomId)
            
            // Update chat room
            let unreadField = currentUserRole == "doctor" ? "unreadCountPatient" : "unreadCountDoctor"
            
            try await db.collection("chats").document(chatRoomId).updateData([
                "lastMessage": encryptedPreview,
                "lastMessageTime": Timestamp(date: Date()),
                unreadField: FieldValue.increment(Int64(1))
            ])
            
        } catch {
            print("❌ Error sending encrypted message: \(error)")
            errorMessage = error.localizedDescription
        }
    }
    
    // MARK: - Mark as Read
    private func markMessagesAsRead() async {
        let unreadMessages = messages.filter { !$0.isRead && $0.senderId != currentUserId }
        
        guard !unreadMessages.isEmpty else { return }
        
        let batch = db.batch()
        
        for message in unreadMessages {
            if let messageId = message.id {
                let ref = db.collection("chats")
                    .document(chatRoomId)
                    .collection("messages")
                    .document(messageId)
                batch.updateData(["isRead": true], forDocument: ref)
            }
        }
        
        // Reset unread count
        let unreadField = currentUserRole == "doctor" ? "unreadCountDoctor" : "unreadCountPatient"
        let chatRef = db.collection("chats").document(chatRoomId)
        batch.updateData([unreadField: 0], forDocument: chatRef)
        
        do {
            try await batch.commit()
            print("✅ Marked \(unreadMessages.count) messages as read")
        } catch {
            print("❌ Error marking as read: \(error)")
        }
    }
    
    nonisolated deinit {
        messagesListener?.remove()
    }
}
