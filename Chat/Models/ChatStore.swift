//
//  ChatStore.swift
//  Chat
//

import Foundation
import Observation
import UIKit

@MainActor
@Observable
final class ChatStore {
    private(set) var conversations: [Conversation] = []
    private(set) var typingConversationID: UUID?

    @ObservationIgnored private var activeConversationID: UUID?
    @ObservationIgnored private let fileURL: URL
    @ObservationIgnored private var replyTasks: [UUID: Task<Void, Never>] = [:]
    @ObservationIgnored private var lastReplies: [UUID: String] = [:]

    init(fileURL: URL? = nil) {
        self.fileURL = fileURL ?? FileManager.default.urls(for: .documentDirectory, in: .userDomainMask)[0]
            .appendingPathComponent("conversations.json")
        if let data = try? Data(contentsOf: self.fileURL),
           let decoded = try? JSONDecoder().decode([Conversation].self, from: data) {
            conversations = decoded
        } else {
            conversations = Self.seedConversations()
            save()
        }
    }

    // MARK: - Reading

    func conversation(_ id: UUID) -> Conversation? {
        conversations.first { $0.id == id }
    }

    func pinnedConversations() -> [Conversation] {
        conversations.filter(\.isPinned).sorted { $0.lastActivity > $1.lastActivity }
    }

    func unpinnedConversations() -> [Conversation] {
        conversations.filter { !$0.isPinned }.sorted { $0.lastActivity > $1.lastActivity }
    }

    // MARK: - Conversation management

    @discardableResult
    func addConversation(name: String, colorIndex: Int) -> UUID {
        let conversation = Conversation(name: name, colorIndex: colorIndex)
        conversations.append(conversation)
        save()
        return conversation.id
    }

    func delete(_ id: UUID) {
        replyTasks[id]?.cancel()
        replyTasks[id] = nil
        lastReplies[id] = nil
        if typingConversationID == id { typingConversationID = nil }
        if activeConversationID == id { activeConversationID = nil }
        conversations.removeAll { $0.id == id }
        save()
    }

    func togglePin(_ id: UUID) {
        guard let cIndex = conversations.firstIndex(where: { $0.id == id }) else { return }
        conversations[cIndex].isPinned.toggle()
        save()
    }

    func rename(_ id: UUID, to name: String) {
        let trimmed = name.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty, let cIndex = conversations.firstIndex(where: { $0.id == id }) else { return }
        conversations[cIndex].name = trimmed
        save()
    }

    func setColor(_ id: UUID, to colorIndex: Int) {
        guard let cIndex = conversations.firstIndex(where: { $0.id == id }) else { return }
        conversations[cIndex].colorIndex = colorIndex
        save()
    }

    func clearMessages(in id: UUID) {
        replyTasks[id]?.cancel()
        replyTasks[id] = nil
        if typingConversationID == id { typingConversationID = nil }
        guard let cIndex = conversations.firstIndex(where: { $0.id == id }) else { return }
        conversations[cIndex].messages.removeAll()
        conversations[cIndex].unreadCount = 0
        save()
    }

    // MARK: - Read state

    func setActive(_ id: UUID?) {
        activeConversationID = id
        if let id { markRead(id) }
    }

    func markRead(_ id: UUID) {
        guard let cIndex = conversations.firstIndex(where: { $0.id == id }),
              conversations[cIndex].unreadCount != 0 else { return }
        conversations[cIndex].unreadCount = 0
        save()
    }

    func markUnread(_ id: UUID) {
        guard let cIndex = conversations.firstIndex(where: { $0.id == id }),
              conversations[cIndex].unreadCount == 0 else { return }
        conversations[cIndex].unreadCount = 1
        save()
    }

    // MARK: - Messages

    func send(_ text: String, in id: UUID) {
        let trimmed = text.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty, let cIndex = conversations.firstIndex(where: { $0.id == id }) else { return }
        conversations[cIndex].messages.append(Message(text: trimmed, isFromMe: true))
        save()
        scheduleReply(for: id, prompt: trimmed)
    }

    func sendPhoto(_ data: Data, in id: UUID) {
        guard let cIndex = conversations.firstIndex(where: { $0.id == id }) else { return }
        conversations[cIndex].messages.append(Message(imageData: data, isFromMe: true))
        save()
        scheduleReply(for: id, prompt: "[Photo]")
    }

    func sendVoice(_ data: Data, duration: Double, in id: UUID) {
        guard let cIndex = conversations.firstIndex(where: { $0.id == id }) else { return }
        conversations[cIndex].messages.append(
            Message(audioData: data, audioDuration: duration, isFromMe: true)
        )
        save()
        scheduleReply(for: id, prompt: "[Voice message]")
    }

    func logCall(duration: Double, in id: UUID) {
        guard let cIndex = conversations.firstIndex(where: { $0.id == id }) else { return }
        conversations[cIndex].messages.append(
            Message(callDuration: max(0, duration), isFromMe: true)
        )
        save()
    }

    func editMessage(_ messageID: UUID, in id: UUID, text: String) {
        let trimmed = text.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty,
              let cIndex = conversations.firstIndex(where: { $0.id == id }),
              let mIndex = conversations[cIndex].messages.firstIndex(where: { $0.id == messageID }),
              conversations[cIndex].messages[mIndex].isFromMe,
              !conversations[cIndex].messages[mIndex].isDeleted,
              conversations[cIndex].messages[mIndex].audioData == nil else { return }
        conversations[cIndex].messages[mIndex].text = trimmed
        conversations[cIndex].messages[mIndex].editedAt = Date()
        save()
    }

    func deleteMessage(_ messageID: UUID, in id: UUID) {
        guard let cIndex = conversations.firstIndex(where: { $0.id == id }),
              let mIndex = conversations[cIndex].messages.firstIndex(where: { $0.id == messageID }),
              conversations[cIndex].messages[mIndex].isFromMe else { return }
        let message = conversations[cIndex].messages[mIndex]
        if let reaction = message.reaction, reaction.hasPrefix("__") { /* never */ }
        conversations[cIndex].messages[mIndex].isDeleted = true
        conversations[cIndex].messages[mIndex].text = ""
        conversations[cIndex].messages[mIndex].imageData = nil
        conversations[cIndex].messages[mIndex].audioData = nil
        conversations[cIndex].messages[mIndex].audioDuration = nil
        conversations[cIndex].messages[mIndex].reaction = nil
        conversations[cIndex].messages[mIndex].editedAt = nil
        save()
    }

    func setReaction(_ emoji: String?, for messageID: UUID, in id: UUID) {
        guard let cIndex = conversations.firstIndex(where: { $0.id == id }),
              let mIndex = conversations[cIndex].messages.firstIndex(where: { $0.id == messageID }),
              !conversations[cIndex].messages[mIndex].isDeleted else { return }
        conversations[cIndex].messages[mIndex].reaction = emoji
        save()
    }

    // MARK: - Replies

    private func scheduleReply(for id: UUID, prompt: String) {
        replyTasks[id]?.cancel()
        typingConversationID = id
        let delay = Double.random(in: 0.9...1.8)
        replyTasks[id] = Task { [weak self] in
            try? await Task.sleep(for: .seconds(delay))
            guard !Task.isCancelled, let self else { return }

            let conversation = self.conversation(id)
            let name = conversation?.name ?? "Friend"
            let previous = self.lastReplies[id]

            let reply = LocalResponder.reply(to: prompt, name: name, avoiding: previous)
            self.deliverReply(reply, to: id)
        }
    }

    private func deliverReply(_ text: String, to id: UUID) {
        defer {
            typingConversationID = nil
            replyTasks[id] = nil
        }
        guard let cIndex = conversations.firstIndex(where: { $0.id == id }) else { return }
        conversations[cIndex].messages.append(Message(text: text, isFromMe: false))
        lastReplies[id] = text
        if activeConversationID != id {
            conversations[cIndex].unreadCount += 1
        }
        save()
    }

    // MARK: - Persistence

    private func save() {
        guard let data = try? JSONEncoder().encode(conversations) else { return }
        try? data.write(to: fileURL, options: .atomic)
    }

    private static func seedConversations() -> [Conversation] {
        let now = Date()
        let maya = Conversation(
            name: "Maya Chen",
            colorIndex: 0,
            createdAt: now.addingTimeInterval(-7200),
            messages: [
                Message(
                    text: "Hey! Just got set up on Chat — how's your day going? 👋",
                    isFromMe: false,
                    date: now.addingTimeInterval(-3600)
                )
            ]
        )
        let alex = Conversation(
            name: "Alex Rivera",
            colorIndex: 2,
            createdAt: now.addingTimeInterval(-86400),
            messages: [
                Message(
                    text: "Are we still on for dinner on Friday?",
                    isFromMe: false,
                    date: now.addingTimeInterval(-86400)
                )
            ]
        )
        return [maya, alex]
    }
}
