//
//  Message.swift
//  assig_10
//
//  Chat message model with encryption
//

import Foundation
import FirebaseFirestore

struct Message: Identifiable, Codable, Equatable {
    @DocumentID var id: String?
    let senderId: String
    let senderName: String
    let senderRole: String // "doctor" or "patient"
    let encryptedText: String // Stored encrypted in Firestore
    let timestamp: Date
    var isRead: Bool
    
    // Transient property - not stored in Firestore
    var decryptedText: String?
    
    enum CodingKeys: String, CodingKey {
        case id
        case senderId
        case senderName
        case senderRole
        case encryptedText
        case timestamp
        case isRead
    }
    
    init(id: String? = nil, senderId: String, senderName: String, senderRole: String, encryptedText: String, timestamp: Date = Date(), isRead: Bool = false) {
        self.id = id
        self.senderId = senderId
        self.senderName = senderName
        self.senderRole = senderRole
        self.encryptedText = encryptedText
        self.timestamp = timestamp
        self.isRead = isRead
        self.decryptedText = nil
    }
    
    init(from decoder: Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)
        _id = try container.decode(DocumentID<String>.self, forKey: .id)
        senderId = try container.decode(String.self, forKey: .senderId)
        senderName = try container.decode(String.self, forKey: .senderName)
        senderRole = try container.decode(String.self, forKey: .senderRole)
        encryptedText = try container.decode(String.self, forKey: .encryptedText)
        
        // Handle Firestore Timestamp
        if let firestoreTimestamp = try? container.decode(Timestamp.self, forKey: .timestamp) {
            timestamp = firestoreTimestamp.dateValue()
        } else {
            timestamp = try container.decode(Date.self, forKey: .timestamp)
        }
        
        isRead = try container.decodeIfPresent(Bool.self, forKey: .isRead) ?? false
        decryptedText = nil
    }
    
    func encode(to encoder: Encoder) throws {
        var container = encoder.container(keyedBy: CodingKeys.self)
        try container.encodeIfPresent(id, forKey: .id)
        try container.encode(senderId, forKey: .senderId)
        try container.encode(senderName, forKey: .senderName)
        try container.encode(senderRole, forKey: .senderRole)
        try container.encode(encryptedText, forKey: .encryptedText)
        try container.encode(Timestamp(date: timestamp), forKey: .timestamp)
        try container.encode(isRead, forKey: .isRead)
    }
    
    // Helper to create encrypted message from plain text
    static func create(
        plainText: String,
        senderId: String,
        senderName: String,
        senderRole: String,
        chatRoomId: String
    ) throws -> Message {
        let encryptedText = try EncryptionManager.shared.encrypt(message: plainText, chatRoomId: chatRoomId)
        
        return Message(
            senderId: senderId,
            senderName: senderName,
            senderRole: senderRole,
            encryptedText: encryptedText,
            timestamp: Date(),
            isRead: false
        )
    }
    
    // Helper to decrypt message
    func decrypt(chatRoomId: String) -> String {
        if let cached = decryptedText {
            return cached
        }
        
        do {
            let decrypted = try EncryptionManager.shared.decrypt(encryptedMessage: encryptedText, chatRoomId: chatRoomId)
            return decrypted
        } catch {
            print("❌ Decryption error: \(error)")
            return "[Unable to decrypt message]"
        }
    }
}

struct ChatRoom: Identifiable, Codable {
    @DocumentID var id: String?
    let doctorId: String
    let doctorName: String
    let patientId: String
    let patientName: String
    var lastMessage: String? // This will be encrypted too
    var lastMessageTime: Date?
    var unreadCountDoctor: Int
    var unreadCountPatient: Int
    
    enum CodingKeys: String, CodingKey {
        case id
        case doctorId
        case doctorName
        case patientId
        case patientName
        case lastMessage
        case lastMessageTime
        case unreadCountDoctor
        case unreadCountPatient
    }
    
    init(id: String? = nil, doctorId: String, doctorName: String, patientId: String, patientName: String, lastMessage: String? = nil, lastMessageTime: Date? = nil, unreadCountDoctor: Int = 0, unreadCountPatient: Int = 0) {
        self.id = id
        self.doctorId = doctorId
        self.doctorName = doctorName
        self.patientId = patientId
        self.patientName = patientName
        self.lastMessage = lastMessage
        self.lastMessageTime = lastMessageTime
        self.unreadCountDoctor = unreadCountDoctor
        self.unreadCountPatient = unreadCountPatient
    }
    
    init(from decoder: Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)
        _id = try container.decode(DocumentID<String>.self, forKey: .id)
        doctorId = try container.decode(String.self, forKey: .doctorId)
        doctorName = try container.decode(String.self, forKey: .doctorName)
        patientId = try container.decode(String.self, forKey: .patientId)
        patientName = try container.decode(String.self, forKey: .patientName)
        lastMessage = try container.decodeIfPresent(String.self, forKey: .lastMessage)
        
        if let firestoreTimestamp = try? container.decodeIfPresent(Timestamp.self, forKey: .lastMessageTime) {
            lastMessageTime = firestoreTimestamp.dateValue()
        } else {
            lastMessageTime = try container.decodeIfPresent(Date.self, forKey: .lastMessageTime)
        }
        
        unreadCountDoctor = try container.decodeIfPresent(Int.self, forKey: .unreadCountDoctor) ?? 0
        unreadCountPatient = try container.decodeIfPresent(Int.self, forKey: .unreadCountPatient) ?? 0
    }
    
    // Decrypt last message for display
    func decryptedLastMessage(chatRoomId: String) -> String? {
        guard let encrypted = lastMessage else { return nil }
        return try? EncryptionManager.shared.decrypt(encryptedMessage: encrypted, chatRoomId: chatRoomId)
    }
}
