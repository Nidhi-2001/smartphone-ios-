//
//  EncryptionManager.swift
//  assig_10
//
//  Created by Nidhi on 12/13/25.
//


//
//  EncryptionManager.swift
//  assig_10
//
//  AES-256 Encryption for Chat Messages
//

import Foundation
import CryptoKit

class EncryptionManager {
    static let shared = EncryptionManager()
    
    // MARK: - Encryption Key Management
    // In production, use a more secure key derivation method
    // For this demo, we'll use a combination of user IDs to generate a symmetric key
    
    private func generateChatKey(for chatRoomId: String) -> SymmetricKey {
        // Use the chat room ID as the basis for the key
        // In production, use a more sophisticated key exchange mechanism
        let keyData = chatRoomId.data(using: .utf8)!
        let hash = SHA256.hash(data: keyData)
        return SymmetricKey(data: hash)
    }
    
    // MARK: - Encrypt Message
    func encrypt(message: String, chatRoomId: String) throws -> String {
        let key = generateChatKey(for: chatRoomId)
        let messageData = message.data(using: .utf8)!
        
        let sealedBox = try AES.GCM.seal(messageData, using: key)
        
        guard let combined = sealedBox.combined else {
            throw EncryptionError.encryptionFailed
        }
        
        // Return base64 encoded encrypted data
        return combined.base64EncodedString()
    }
    
    // MARK: - Decrypt Message
    func decrypt(encryptedMessage: String, chatRoomId: String) throws -> String {
        let key = generateChatKey(for: chatRoomId)
        
        guard let combined = Data(base64Encoded: encryptedMessage) else {
            throw EncryptionError.invalidData
        }
        
        let sealedBox = try AES.GCM.SealedBox(combined: combined)
        let decryptedData = try AES.GCM.open(sealedBox, using: key)
        
        guard let decryptedMessage = String(data: decryptedData, encoding: .utf8) else {
            throw EncryptionError.decryptionFailed
        }
        
        return decryptedMessage
    }
}

// MARK: - Encryption Errors
enum EncryptionError: LocalizedError {
    case encryptionFailed
    case decryptionFailed
    case invalidData
    
    var errorDescription: String? {
        switch self {
        case .encryptionFailed: return "Failed to encrypt message"
        case .decryptionFailed: return "Failed to decrypt message"
        case .invalidData: return "Invalid encrypted data"
        }
    }
}