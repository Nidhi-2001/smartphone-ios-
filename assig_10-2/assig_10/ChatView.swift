//
//  ChatView.swift
//  assig_10
//
//  Real-time encrypted chat interface
//

import SwiftUI

struct ChatView: View {
    @StateObject private var viewModel: ChatViewModel
    @Environment(\.dismiss) private var dismiss
    
    @State private var messageText = ""
    @FocusState private var isInputFocused: Bool
    
    let recipientName: String
    let currentUserName: String
    
    init(chatRoomId: String, currentUserId: String, currentUserRole: String, currentUserName: String, recipientName: String) {
        _viewModel = StateObject(wrappedValue: ChatViewModel(
            chatRoomId: chatRoomId,
            currentUserId: currentUserId,
            currentUserRole: currentUserRole
        ))
        self.currentUserName = currentUserName
        self.recipientName = recipientName
    }
    
    var body: some View {
        VStack(spacing: 0) {
            // Encryption Indicator
            HStack(spacing: 8) {
                Image(systemName: "lock.shield.fill")
                    .foregroundColor(.green)
                    .font(.caption)
                
                Text("End-to-End Encrypted")
                    .font(.caption)
                    .foregroundColor(.secondary)
                
                Spacer()
            }
            .padding(.horizontal)
            .padding(.vertical, 8)
            .background(Color.green.opacity(0.1))
            
            // Messages List
            ScrollViewReader { proxy in
                ScrollView {
                    LazyVStack(spacing: 12) {
                        ForEach(viewModel.messages) { message in
                            MessageBubble(
                                message: message,
                                isCurrentUser: message.senderId == viewModel.currentUserId,
                                chatRoomId: viewModel.chatRoomId
                            )
                            .id(message.id)
                        }
                    }
                    .padding()
                }
                .onChange(of: viewModel.messages.count) { _, _ in
                    if let lastMessage = viewModel.messages.last {
                        withAnimation {
                            proxy.scrollTo(lastMessage.id, anchor: .bottom)
                        }
                    }
                }
                .onAppear {
                    if let lastMessage = viewModel.messages.last {
                        proxy.scrollTo(lastMessage.id, anchor: .bottom)
                    }
                }
            }
            
            Divider()
            
            // Input Bar
            HStack(spacing: 12) {
                TextField("Type a message...", text: $messageText, axis: .vertical)
                    .textFieldStyle(.plain)
                    .padding(12)
                    .background(Color(.systemGray6))
                    .cornerRadius(20)
                    .focused($isInputFocused)
                    .lineLimit(1...5)
                
                Button {
                    sendMessage()
                } label: {
                    Image(systemName: "arrow.up.circle.fill")
                        .font(.system(size: 32))
                        .foregroundColor(messageText.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty ? .gray : .blue)
                }
                .disabled(messageText.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty)
            }
            .padding()
            .background(Color(.systemBackground))
        }
        .navigationTitle(recipientName)
        .navigationBarTitleDisplayMode(.inline)
        .toolbar {
            ToolbarItem(placement: .navigationBarTrailing) {
                HStack(spacing: 4) {
                    Image(systemName: "lock.fill")
                        .font(.caption)
                        .foregroundColor(.green)
                    Text("Encrypted")
                        .font(.caption)
                        .foregroundColor(.green)
                }
            }
        }
        .onAppear {
            viewModel.startListening()
            isInputFocused = true
        }
        .onDisappear {
            viewModel.stopListening()
        }
    }
    
    private func sendMessage() {
        Task {
            await viewModel.sendMessage(text: messageText, senderName: currentUserName)
            messageText = ""
            
            // Haptic feedback
            UIImpactFeedbackGenerator(style: .light).impactOccurred()
        }
    }
}

// MARK: - Message Bubble (Updated to Decrypt)
struct MessageBubble: View {
    let message: Message
    let isCurrentUser: Bool
    let chatRoomId: String
    
    @State private var showEncryptedText = false
    
    private var displayText: String {
        message.decryptedText ?? message.decrypt(chatRoomId: chatRoomId)
    }
    
    var body: some View {
        HStack {
            if isCurrentUser { Spacer(minLength: 60) }
            
            VStack(alignment: isCurrentUser ? .trailing : .leading, spacing: 4) {
                if !isCurrentUser {
                    Text(message.senderName)
                        .font(.caption)
                        .foregroundColor(.secondary)
                }
                
                VStack(alignment: isCurrentUser ? .trailing : .leading, spacing: 4) {
                    Text(showEncryptedText ? message.encryptedText : displayText)
                        .padding(12)
                        .background(isCurrentUser ? Color.blue : Color(.systemGray5))
                        .foregroundColor(isCurrentUser ? .white : .primary)
                        .cornerRadius(16)
                        .contextMenu {
                            Button {
                                showEncryptedText.toggle()
                            } label: {
                                Label(showEncryptedText ? "Show Decrypted" : "Show Encrypted",
                                      systemImage: showEncryptedText ? "lock.open.fill" : "lock.fill")
                            }
                            
                            Button {
                                UIPasteboard.general.string = displayText
                            } label: {
                                Label("Copy Message", systemImage: "doc.on.doc")
                            }
                        }
                    
                    HStack(spacing: 4) {
                        Image(systemName: "lock.fill")
                            .font(.caption2)
                            .foregroundColor(.green)
                        
                        Text(message.timestamp, format: .dateTime.hour().minute())
                            .font(.caption2)
                            .foregroundColor(.secondary)
                        
                        if isCurrentUser && message.isRead {
                            Image(systemName: "checkmark.circle.fill")
                                .font(.caption2)
                                .foregroundColor(.blue)
                        }
                    }
                }
            }
            
            if !isCurrentUser { Spacer(minLength: 60) }
        }
    }
}
