//
//  ConversationsView.swift
//  Chat
//

import SwiftUI

struct ConversationsView: View {
    @Environment(ChatStore.self) private var store
    @Environment(\.theme) private var theme

    @State private var path: [UUID] = []
    @State private var showNewChat = false
    @State private var pendingChatID: UUID?
    @State private var showSettings = false
    @State private var searchText = ""

    private var pinned: [Conversation] {
        store.pinnedConversations().filter(matches)
    }

    private var others: [Conversation] {
        store.unpinnedConversations().filter(matches)
    }

    private var isSearching: Bool {
        !searchText.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty
    }

    var body: some View {
        NavigationStack(path: $path) {
            List {
                if !pinned.isEmpty {
                    Section {
                        ForEach(pinned) { conversation in
                            row(for: conversation)
                        }
                    } header: {
                        Label("Pinned", systemImage: "pin.fill")
                            .font(.caption.weight(.semibold))
                            .foregroundStyle(.secondary)
                    }
                }
                if !others.isEmpty {
                    Section {
                        ForEach(others) { conversation in
                            row(for: conversation)
                        }
                    } header: {
                        if !pinned.isEmpty {
                            Text("Messages")
                                .font(.caption.weight(.semibold))
                                .foregroundStyle(.secondary)
                        }
                    }
                }
            }
            .listStyle(.plain)
            .navigationTitle("Chats")
            .searchable(
                text: $searchText,
                placement: .navigationBarDrawer(displayMode: .always),
                prompt: "Search chats"
            )
            .overlay {
                if store.conversations.isEmpty {
                    ContentUnavailableView {
                        Label("No Conversations", systemImage: "bubble.left.and.bubble.right")
                    } description: {
                        Text("Start a chat and say hello.")
                    } actions: {
                        Button("New Chat") { showNewChat = true }
                            .buttonStyle(.borderedProminent)
                    }
                } else if isSearching && pinned.isEmpty && others.isEmpty {
                    ContentUnavailableView.search(text: searchText)
                }
            }
            .toolbar {
                ToolbarItem(placement: .topBarLeading) {
                    Button {
                        showSettings = true
                    } label: {
                        Image(systemName: "person.crop.circle")
                            .font(.title3)
                    }
                    .accessibilityLabel("Settings")
                }
                ToolbarItem(placement: .topBarTrailing) {
                    Button {
                        showNewChat = true
                    } label: {
                        Image(systemName: "square.and.pencil")
                    }
                    .accessibilityLabel("New Chat")
                }
            }
            .navigationDestination(for: UUID.self) { id in
                ChatView(conversationID: id)
            }
            .sheet(isPresented: $showNewChat, onDismiss: {
                if let id = pendingChatID {
                    pendingChatID = nil
                    path.append(id)
                }
            }) {
                NewConversationView { id in
                    pendingChatID = id
                    showNewChat = false
                }
            }
            .sheet(isPresented: $showSettings) {
                SettingsView()
            }
        }
    }

    @ViewBuilder
    private func row(for conversation: Conversation) -> some View {
        NavigationLink(value: conversation.id) {
            ConversationRow(conversation: conversation, query: searchText)
        }
        .swipeActions(edge: .trailing, allowsFullSwipe: false) {
            Button(role: .destructive) {
                withAnimation { store.delete(conversation.id) }
            } label: {
                Label("Delete", systemImage: "trash")
            }
            Button {
                withAnimation { store.togglePin(conversation.id) }
            } label: {
                Label(
                    conversation.isPinned ? "Unpin" : "Pin",
                    systemImage: conversation.isPinned ? "pin.slash" : "pin"
                )
            }
            .tint(.orange)
        }
        .contextMenu {
            Button {
                store.togglePin(conversation.id)
            } label: {
                Label(
                    conversation.isPinned ? "Unpin" : "Pin",
                    systemImage: conversation.isPinned ? "pin.slash.fill" : "pin.fill"
                )
            }
            if conversation.unreadCount > 0 {
                Button {
                    store.markRead(conversation.id)
                } label: {
                    Label("Mark as Read", systemImage: "envelope.open")
                }
            } else {
                Button {
                    store.markUnread(conversation.id)
                } label: {
                    Label("Mark as Unread", systemImage: "envelope.badge")
                }
            }
            Button(role: .destructive) {
                store.delete(conversation.id)
            } label: {
                Label("Delete", systemImage: "trash")
            }
        }
    }

    private func matches(_ conversation: Conversation) -> Bool {
        let query = searchText.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !query.isEmpty else { return true }
        if conversation.name.localizedCaseInsensitiveContains(query) { return true }
        return conversation.messages.contains { message in
            !message.isDeleted && message.text.localizedCaseInsensitiveContains(query)
        }
    }
}

private struct ConversationRow: View {
    let conversation: Conversation
    let query: String

    @Environment(\.theme) private var theme

    private var isUnread: Bool { conversation.unreadCount > 0 }

    var body: some View {
        HStack(spacing: 12) {
            AvatarView(name: conversation.name, colorIndex: conversation.colorIndex, size: 54)
            VStack(alignment: .leading, spacing: 3) {
                HStack(spacing: 5) {
                    Text(conversation.name)
                        .font(.headline)
                        .fontWeight(isUnread ? .bold : .semibold)
                        .foregroundStyle(.primary)
                        .lineLimit(1)
                    if conversation.isPinned {
                        Image(systemName: "pin.fill")
                            .font(.system(size: 10, weight: .semibold))
                            .foregroundStyle(.secondary)
                            .rotationEffect(.degrees(45))
                    }
                }
                preview
                    .font(.subheadline)
                    .foregroundStyle(isUnread ? Color.primary : Color.secondary)
                    .lineLimit(2)
            }
            Spacer(minLength: 8)
            VStack(alignment: .trailing, spacing: 6) {
                if let last = conversation.lastMessage {
                    Text(last.date, format: rowDateFormat(for: last.date))
                        .font(.caption2)
                        .foregroundStyle(isUnread ? theme : Color.secondary)
                }
                if isUnread {
                    Text("\(conversation.unreadCount)")
                        .font(.caption2.weight(.bold))
                        .foregroundStyle(.white)
                        .frame(minWidth: 20, minHeight: 20)
                        .padding(.horizontal, 4)
                        .background(Capsule().fill(theme))
                        .accessibilityLabel("\(conversation.unreadCount) unread")
                }
            }
        }
        .padding(.vertical, 4)
    }

    private var preview: Text {
        let trimmed = query.trimmingCharacters(in: .whitespacesAndNewlines)
        if !trimmed.isEmpty,
           let match = conversation.messages.last(where: {
               !$0.isDeleted && $0.text.localizedCaseInsensitiveContains(trimmed)
           }),
           !conversation.name.localizedCaseInsensitiveContains(trimmed) {
            return Text(match.isFromMe ? "You: \(match.text)" : match.text)
        }
        return Text(conversation.previewText)
    }

    private func rowDateFormat(for date: Date) -> Date.FormatStyle {
        let calendar = Calendar.current
        if calendar.isDateInToday(date) {
            return .dateTime.hour().minute()
        } else if calendar.isDate(date, equalTo: .now, toGranularity: .year) {
            return .dateTime.weekday(.abbreviated)
        } else {
            return .dateTime.month(.abbreviated).day()
        }
    }
}

#Preview {
    ConversationsView()
        .environment(ChatStore())
}
