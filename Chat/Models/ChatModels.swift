//
//  ChatModels.swift
//  Chat
//

import Foundation

struct Message: Identifiable, Codable, Hashable {
    var id = UUID()
    var text = ""
    var imageData: Data?
    var audioData: Data?
    var audioDuration: Double?
    var callDuration: Double?
    var isFromMe = false
    var date = Date()
    var reaction: String?
    var editedAt: Date?
    var isDeleted = false

    enum CodingKeys: String, CodingKey {
        case id, text, imageData, audioData, audioDuration, callDuration, isFromMe, date, reaction, editedAt, isDeleted
    }

    init(
        text: String = "",
        imageData: Data? = nil,
        audioData: Data? = nil,
        audioDuration: Double? = nil,
        callDuration: Double? = nil,
        isFromMe: Bool,
        date: Date = Date(),
        reaction: String? = nil,
        editedAt: Date? = nil,
        isDeleted: Bool = false
    ) {
        self.text = text
        self.imageData = imageData
        self.audioData = audioData
        self.audioDuration = audioDuration
        self.callDuration = callDuration
        self.isFromMe = isFromMe
        self.date = date
        self.reaction = reaction
        self.editedAt = editedAt
        self.isDeleted = isDeleted
    }

    init(from decoder: Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)
        id = try container.decodeIfPresent(UUID.self, forKey: .id) ?? UUID()
        text = try container.decodeIfPresent(String.self, forKey: .text) ?? ""
        imageData = try container.decodeIfPresent(Data.self, forKey: .imageData)
        audioData = try container.decodeIfPresent(Data.self, forKey: .audioData)
        audioDuration = try container.decodeIfPresent(Double.self, forKey: .audioDuration)
        callDuration = try container.decodeIfPresent(Double.self, forKey: .callDuration)
        isFromMe = try container.decodeIfPresent(Bool.self, forKey: .isFromMe) ?? false
        date = try container.decodeIfPresent(Date.self, forKey: .date) ?? Date()
        reaction = try container.decodeIfPresent(String.self, forKey: .reaction)
        editedAt = try container.decodeIfPresent(Date.self, forKey: .editedAt)
        isDeleted = try container.decodeIfPresent(Bool.self, forKey: .isDeleted) ?? false
    }
}

struct Conversation: Identifiable, Codable, Hashable {
    var id = UUID()
    var name: String
    var colorIndex: Int
    var createdAt = Date()
    var messages: [Message] = []
    var isPinned = false
    var unreadCount = 0

    var lastMessage: Message? { messages.last }

    var lastActivity: Date {
        max(messages.last?.date ?? createdAt, createdAt)
    }

    var previewText: String {
        guard let last = messages.last else { return "No messages yet" }
        if last.isDeleted { return "Message deleted" }
        if let callDuration = last.callDuration {
            return "📞 Call ended · \(formatVoiceDuration(callDuration))"
        }
        var body = last.text
        if last.imageData != nil {
            body = body.isEmpty ? "📷 Photo" : "📷 \(body)"
        } else if last.audioData != nil {
            body = "🎤 Voice message"
        }
        return last.isFromMe ? "You: \(body)" : body
    }

    enum CodingKeys: String, CodingKey {
        case id, name, colorIndex, createdAt, messages, isPinned, unreadCount
    }

    init(
        name: String,
        colorIndex: Int,
        createdAt: Date = Date(),
        messages: [Message] = [],
        isPinned: Bool = false,
        unreadCount: Int = 0
    ) {
        self.name = name
        self.colorIndex = colorIndex
        self.createdAt = createdAt
        self.messages = messages
        self.isPinned = isPinned
        self.unreadCount = unreadCount
    }

    init(from decoder: Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)
        id = try container.decodeIfPresent(UUID.self, forKey: .id) ?? UUID()
        name = try container.decodeIfPresent(String.self, forKey: .name) ?? "Chat"
        colorIndex = try container.decodeIfPresent(Int.self, forKey: .colorIndex) ?? 0
        createdAt = try container.decodeIfPresent(Date.self, forKey: .createdAt) ?? Date()
        messages = try container.decodeIfPresent([Message].self, forKey: .messages) ?? []
        isPinned = try container.decodeIfPresent(Bool.self, forKey: .isPinned) ?? false
        unreadCount = try container.decodeIfPresent(Int.self, forKey: .unreadCount) ?? 0
    }
}

func formatVoiceDuration(_ seconds: Double) -> String {
    let total = max(0, Int(seconds.rounded()))
    return String(format: "%d:%02d", total / 60, total % 60)
}
