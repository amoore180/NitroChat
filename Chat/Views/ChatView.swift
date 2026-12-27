//
//  ChatView.swift
//  Chat
//

import SwiftUI
import PhotosUI
import UIKit

struct ChatView: View {
    let conversationID: UUID

    @Environment(ChatStore.self) private var store
    @Environment(\.theme) private var theme

    @State private var draft = ""
    @State private var editingMessageID: UUID?
    @State private var showPhotoPicker = false
    @State private var photoItem: PhotosPickerItem?
    @State private var viewerImage: ImagePreview?
    @State private var showInfo = false
    @State private var showCall = false
    @State private var voice = VoiceRecorder()
    @State private var recordingStartedAt: Date?
    @State private var showPhotoDeniedAlert = false
    @State private var showMicAlert = false
    @FocusState private var inputFocused: Bool

    private static let reactionEmojis = ["❤️", "👍", "😂", "😮", "😢", "🔥"]

    private var conversation: Conversation? {
        store.conversation(conversationID)
    }

    private var trimmedDraft: String {
        draft.trimmingCharacters(in: .whitespacesAndNewlines)
    }

    private var canSend: Bool {
        !trimmedDraft.isEmpty
    }

    var body: some View {
        Group {
            if let conversation {
                chat(conversation)
            } else {
                ContentUnavailableView(
                    "Conversation Not Found",
                    systemImage: "bubble.left.and.exclamationmark.bubble.right"
                )
            }
        }
        .navigationBarTitleDisplayMode(.inline)
        .onAppear { store.setActive(conversationID) }
        .onDisappear {
            store.setActive(nil)
            voice.stopPlayback()
        }
        .sheet(isPresented: $showInfo) {
            ChatInfoView(conversationID: conversationID)
        }
        .fullScreenCover(item: $viewerImage) { preview in
            ImageViewer(data: preview.data)
        }
        .fullScreenCover(isPresented: $showCall) {
            CallView(conversationID: conversationID)
        }
        .photosPicker(isPresented: $showPhotoPicker, selection: $photoItem, matching: .images)
        .onChange(of: photoItem) { _, item in
            guard let item else { return }
            Task { await handlePhoto(item) }
        }
        .alert("Microphone Access Needed", isPresented: $showMicAlert) {
            Button("OK", role: .cancel) {}
        } message: {
            Text("Allow microphone access in Settings to record voice messages.")
        }
    }

    private func chat(_ conversation: Conversation) -> some View {
        ScrollViewReader { proxy in
            ScrollView {
                LazyVStack(spacing: 0) {
                    ForEach(sections(of: conversation), id: \.day) { section in
                        dayLabel(section.day)
                        ForEach(Array(section.messages.enumerated()), id: \.element.id) { index, message in
                            let previous = index > 0 ? section.messages[index - 1] : nil
                            let next = index + 1 < section.messages.count ? section.messages[index + 1] : nil
                            if let callDuration = message.callDuration {
                                CallEntryView(duration: callDuration)
                                    .padding(.vertical, 8)
                                    .id(message.id)
                            } else {
                                MessageBubble(
                                    message: message,
                                    showTime: isEndOfGroup(message, next: next),
                                    isPlayingAudio: voice.playingMessageID == message.id,
                                    onTapImage: {
                                        if let data = message.imageData {
                                            viewerImage = ImagePreview(data: data)
                                        }
                                    },
                                    onTapAudio: {
                                        if let data = message.audioData {
                                            voice.togglePlayback(of: data, messageID: message.id)
                                        }
                                    },
                                    onRemoveReaction: {
                                        withAnimation(.snappy) {
                                            store.setReaction(nil, for: message.id, in: conversationID)
                                        }
                                    }
                                )
                                .padding(.top, isStartOfGroup(message, previous: previous) ? 10 : 2)
                                .padding(.bottom, message.reaction != nil ? 10 : 0)
                                .contextMenu { messageMenu(for: message) }
                                .id(message.id)
                            }
                        }
                    }
                    if store.typingConversationID == conversation.id {
                        TypingBubble()
                            .padding(.top, 10)
                    }
                    Color.clear
                        .frame(height: 1)
                        .id("bottom")
                }
                .padding(.horizontal, 14)
                .padding(.top, 4)
                .padding(.bottom, 8)
            }
            .scrollDismissesKeyboard(.interactively)
            .onAppear {
                scrollToBottom(proxy, animated: false)
            }
            .onChange(of: conversation.messages.count) { _, _ in
                scrollToBottom(proxy)
            }
            .onChange(of: store.typingConversationID) { _, newValue in
                if newValue == conversation.id {
                    scrollToBottom(proxy)
                }
            }
            .onChange(of: voice.playingMessageID) { _, _ in }
        }
        .safeAreaInset(edge: .bottom) {
            inputBar
        }
        .toolbar {
            ToolbarItem(placement: .principal) {
                Button {
                    showInfo = true
                } label: {
                    header(for: conversation)
                }
                .buttonStyle(.plain)
            }
            ToolbarItem(placement: .topBarTrailing) {
                Button {
                    showCall = true
                } label: {
                    Image(systemName: "phone.fill")
                }
                .accessibilityLabel("Call")
            }
        }
    }

    private func header(for conversation: Conversation) -> some View {
        HStack(spacing: 8) {
            AvatarView(name: conversation.name, colorIndex: conversation.colorIndex, size: 30)
            VStack(alignment: .leading, spacing: 0) {
                HStack(spacing: 3) {
                    Text(conversation.name)
                        .font(.subheadline.weight(.semibold))
                        .foregroundStyle(.primary)
                        .lineLimit(1)
                    Image(systemName: "chevron.right")
                        .font(.system(size: 9, weight: .bold))
                        .foregroundStyle(.tertiary)
                }
                Text(store.typingConversationID == conversation.id ? "typing…" : "Online")
                    .font(.caption2)
                    .foregroundStyle(store.typingConversationID == conversation.id ? theme : Color.secondary)
            }
        }
    }

    private var inputBar: some View {
        VStack(spacing: 0) {
            if editingMessageID != nil {
                HStack(spacing: 6) {
                    Image(systemName: "pencil")
                        .font(.caption.weight(.semibold))
                        .foregroundStyle(theme)
                    Text("Editing message")
                        .font(.caption.weight(.semibold))
                    Spacer()
                    Button {
                        cancelEditing()
                    } label: {
                        Image(systemName: "xmark.circle.fill")
                            .foregroundStyle(.secondary)
                    }
                    .accessibilityLabel("Cancel editing")
                }
                .padding(.horizontal, 18)
                .padding(.top, 8)
            }

            if voice.isRecording {
                recordingBar
            } else {
                HStack(alignment: .bottom, spacing: 8) {
                    if editingMessageID == nil {
                        Button {
                            showPhotoPicker = true
                        } label: {
                            Image(systemName: "photo")
                                .font(.system(size: 18, weight: .semibold))
                                .foregroundStyle(theme)
                                .frame(width: 38, height: 38)
                                .background(Circle().fill(Color(.secondarySystemBackground)))
                        }
                        .accessibilityLabel("Send Photo")
                    }

                    TextField("Message", text: $draft, axis: .vertical)
                        .lineLimit(1...4)
                        .focused($inputFocused)
                        .padding(.horizontal, 16)
                        .padding(.vertical, 9)
                        .background(
                            RoundedRectangle(cornerRadius: 19, style: .continuous)
                                .fill(Color(.secondarySystemBackground))
                        )
                        .overlay(
                            RoundedRectangle(cornerRadius: 19, style: .continuous)
                                .stroke(Color(.separator).opacity(0.4), lineWidth: 0.5)
                        )

                    trailingButton
                }
                .padding(.horizontal, 12)
                .padding(.vertical, 8)
            }
        }
        .background(.bar, ignoresSafeAreaEdges: .bottom)
    }

    @ViewBuilder
    private var trailingButton: some View {
        if editingMessageID != nil {
            Button(action: submit) {
                Image(systemName: "checkmark")
                    .font(.system(size: 16, weight: .bold))
                    .foregroundStyle(.white)
                    .frame(width: 38, height: 38)
                    .background(Circle().fill(canSend ? theme : Color(.systemGray3)))
            }
            .disabled(!canSend)
            .accessibilityLabel("Save")
        } else if canSend {
            Button(action: submit) {
                Image(systemName: "arrow.up")
                    .font(.system(size: 17, weight: .bold))
                    .foregroundStyle(.white)
                    .frame(width: 38, height: 38)
                    .background(Circle().fill(theme))
            }
            .accessibilityLabel("Send")
        } else {
            Button(action: startRecording) {
                Image(systemName: "mic.fill")
                    .font(.system(size: 16, weight: .semibold))
                    .foregroundStyle(theme)
                    .frame(width: 38, height: 38)
                    .background(Circle().fill(Color(.secondarySystemBackground)))
            }
            .accessibilityLabel("Record Voice Message")
        }
    }

    private var recordingBar: some View {
        HStack(spacing: 12) {
            Button {
                voice.cancelRecording()
                recordingStartedAt = nil
            } label: {
                Image(systemName: "xmark")
                    .font(.system(size: 14, weight: .bold))
                    .foregroundStyle(.secondary)
                    .frame(width: 34, height: 34)
                    .background(Circle().fill(Color(.secondarySystemBackground)))
            }
            .accessibilityLabel("Cancel Recording")

            HStack(spacing: 8) {
                Circle()
                    .fill(.red)
                    .frame(width: 9, height: 9)
                Text("Recording")
                    .font(.subheadline.weight(.medium))
                if let recordingStartedAt {
                    Text(recordingStartedAt, style: .timer)
                        .font(.subheadline.monospacedDigit())
                        .foregroundStyle(.secondary)
                }
                Spacer()
            }
            .padding(.horizontal, 14)
            .padding(.vertical, 9)
            .background(
                RoundedRectangle(cornerRadius: 19, style: .continuous)
                    .fill(Color(.secondarySystemBackground))
            )

            Button(action: finishRecording) {
                Image(systemName: "arrow.up")
                    .font(.system(size: 17, weight: .bold))
                    .foregroundStyle(.white)
                    .frame(width: 38, height: 38)
                    .background(Circle().fill(theme))
            }
            .accessibilityLabel("Send Voice Message")
        }
        .padding(.horizontal, 12)
        .padding(.vertical, 8)
    }

    // MARK: - Actions

    private func submit() {
        let text = trimmedDraft
        guard !text.isEmpty else { return }
        UIImpactFeedbackGenerator(style: .light).impactOccurred()
        if let editingMessageID {
            store.editMessage(editingMessageID, in: conversationID, text: text)
            self.editingMessageID = nil
        } else {
            store.send(text, in: conversationID)
        }
        draft = ""
    }

    private func startEditing(_ message: Message) {
        editingMessageID = message.id
        draft = message.text
        inputFocused = true
    }

    private func cancelEditing() {
        editingMessageID = nil
        draft = ""
    }

    private func handlePhoto(_ item: PhotosPickerItem) async {
        defer { photoItem = nil }
        guard let data = try? await item.loadTransferable(type: Data.self),
              let compressed = ImageCompressor.compress(data) else { return }
        UIImpactFeedbackGenerator(style: .light).impactOccurred()
        store.sendPhoto(compressed, in: conversationID)
    }

    private func startRecording() {
        inputFocused = false
        Task {
            let started = await voice.startRecording()
            if started {
                recordingStartedAt = Date()
                UIImpactFeedbackGenerator(style: .medium).impactOccurred()
            } else if voice.permissionDenied {
                showMicAlert = true
            }
        }
    }

    private func finishRecording() {
        recordingStartedAt = nil
        guard let result = voice.stopRecording() else { return }
        UIImpactFeedbackGenerator(style: .light).impactOccurred()
        store.sendVoice(result.data, duration: result.duration, in: conversationID)
    }

    @ViewBuilder
    private func messageMenu(for message: Message) -> some View {
        if !message.isDeleted {
            Menu {
                ForEach(Self.reactionEmojis, id: \.self) { emoji in
                    Button(emoji) {
                        withAnimation(.snappy) {
                            store.setReaction(emoji, for: message.id, in: conversationID)
                        }
                        UIImpactFeedbackGenerator(style: .light).impactOccurred()
                    }
                }
                if message.reaction != nil {
                    Button("Remove Reaction", systemImage: "xmark.circle") {
                        withAnimation(.snappy) {
                            store.setReaction(nil, for: message.id, in: conversationID)
                        }
                    }
                }
            } label: {
                Label("React", systemImage: "face.smiling")
            }
            if !message.text.isEmpty {
                Button {
                    UIPasteboard.general.string = message.text
                } label: {
                    Label("Copy", systemImage: "doc.on.doc")
                }
            }
            if message.isFromMe && message.audioData == nil {
                Button {
                    startEditing(message)
                } label: {
                    Label("Edit", systemImage: "pencil")
                }
            }
            if message.isFromMe {
                Button(role: .destructive) {
                    withAnimation(.snappy) {
                        store.deleteMessage(message.id, in: conversationID)
                    }
                } label: {
                    Label("Delete", systemImage: "trash")
                }
            }
        }
    }

    // MARK: - Scrolling

    private func scrollToBottom(_ proxy: ScrollViewProxy, animated: Bool = true) {
        if animated {
            withAnimation(.easeOut(duration: 0.25)) {
                proxy.scrollTo("bottom", anchor: .bottom)
            }
        } else {
            proxy.scrollTo("bottom", anchor: .bottom)
        }
    }

    // MARK: - Sections

    private func sections(of conversation: Conversation) -> [MessageSection] {
        let grouped = Dictionary(grouping: conversation.messages) { message in
            Calendar.current.startOfDay(for: message.date)
        }
        return grouped.keys.sorted().map { day in
            MessageSection(
                day: day,
                messages: grouped[day, default: []].sorted { $0.date < $1.date }
            )
        }
    }

    private func isStartOfGroup(_ message: Message, previous: Message?) -> Bool {
        guard let previous else { return true }
        return previous.isFromMe != message.isFromMe
            || message.date.timeIntervalSince(previous.date) > 300
    }

    private func isEndOfGroup(_ message: Message, next: Message?) -> Bool {
        guard let next else { return true }
        return next.isFromMe != message.isFromMe
            || next.date.timeIntervalSince(message.date) > 300
    }

    private func dayLabel(_ day: Date) -> some View {
        Text(dayLabelText(day))
            .font(.caption.weight(.semibold))
            .foregroundStyle(.secondary)
            .padding(.horizontal, 12)
            .padding(.vertical, 5)
            .background(Capsule().fill(Color(.secondarySystemBackground)))
            .padding(.vertical, 10)
    }

    private func dayLabelText(_ day: Date) -> String {
        let calendar = Calendar.current
        if calendar.isDateInToday(day) {
            return "Today"
        } else if calendar.isDateInYesterday(day) {
            return "Yesterday"
        } else {
            return day.formatted(.dateTime.weekday(.wide).month().day())
        }
    }
}

private struct MessageSection {
    let day: Date
    let messages: [Message]
}

// MARK: - Call Entry

private struct CallEntryView: View {
    let duration: Double

    var body: some View {
        Label("Call ended · \(formatVoiceDuration(duration))", systemImage: "phone.down.fill")
            .font(.caption.weight(.semibold))
            .foregroundStyle(.secondary)
            .padding(.horizontal, 12)
            .padding(.vertical, 6)
            .background(Capsule().fill(Color(.secondarySystemBackground)))
            .frame(maxWidth: .infinity, alignment: .center)
    }
}

// MARK: - Message Bubble

private struct MessageBubble: View {
    let message: Message
    let showTime: Bool
    let isPlayingAudio: Bool
    let onTapImage: () -> Void
    let onTapAudio: () -> Void
    let onRemoveReaction: () -> Void

    @Environment(\.theme) private var theme

    private var bubbleShape: UnevenRoundedRectangle {
        UnevenRoundedRectangle(
            cornerRadii: .init(
                topLeading: 19,
                bottomLeading: message.isFromMe ? 19 : 5,
                bottomTrailing: message.isFromMe ? 5 : 19,
                topTrailing: 19
            ),
            style: .continuous
        )
    }

    var body: some View {
        VStack(alignment: message.isFromMe ? .trailing : .leading, spacing: 3) {
            bubbleContent
                .overlay(alignment: message.isFromMe ? .bottomLeading : .bottomTrailing) {
                    if let reaction = message.reaction {
                        Button(action: onRemoveReaction) {
                            Text(reaction)
                                .font(.system(size: 13))
                                .padding(.horizontal, 5)
                                .padding(.vertical, 2)
                                .background(
                                    Capsule()
                                        .fill(Color(.secondarySystemBackground))
                                        .shadow(color: .black.opacity(0.15), radius: 2, y: 1)
                                )
                        }
                        .buttonStyle(.plain)
                        .offset(x: message.isFromMe ? -5 : 5, y: 9)
                        .transition(.scale.combined(with: .opacity))
                        .accessibilityLabel("Remove reaction")
                    }
                }
            if showTime && !message.isDeleted {
                Text(message.date, format: .dateTime.hour().minute())
                    .font(.caption2)
                    .foregroundStyle(.secondary)
                    .padding(.horizontal, 4)
            }
        }
        .frame(maxWidth: .infinity, alignment: message.isFromMe ? .trailing : .leading)
    }

    @ViewBuilder
    private var bubbleContent: some View {
        if message.isDeleted {
            Text("Message deleted")
                .font(.subheadline.italic())
                .foregroundStyle(.secondary)
                .padding(.horizontal, 14)
                .padding(.vertical, 9)
                .background(bubbleShape.fill(Color(.secondarySystemBackground)).opacity(0.7))
                .frame(maxWidth: 300, alignment: message.isFromMe ? .trailing : .leading)
        } else if let data = message.imageData {
            VStack(alignment: .trailing, spacing: 6) {
                MessageImageView(data: data)
                    .onTapGesture(perform: onTapImage)
                if !message.text.isEmpty {
                    Text(message.text)
                        .font(.body)
                        .foregroundStyle(message.isFromMe ? Color.white : Color.primary)
                        .padding(.horizontal, 6)
                        .padding(.bottom, 2)
                        .frame(maxWidth: 228, alignment: .leading)
                }
            }
            .padding(4)
            .background(bubbleShape.fill(message.isFromMe ? theme : Color(.secondarySystemBackground)))
        } else if message.audioData != nil {
            Button(action: onTapAudio) {
                HStack(spacing: 10) {
                    Image(systemName: isPlayingAudio ? "pause.circle.fill" : "play.circle.fill")
                        .font(.system(size: 30))
                    VStack(alignment: .leading, spacing: 1) {
                        Text("Voice message")
                            .font(.subheadline.weight(.medium))
                        Text(formatVoiceDuration(message.audioDuration ?? 0))
                            .font(.caption)
                            .opacity(0.8)
                    }
                    .frame(maxWidth: .infinity, alignment: .leading)
                }
                .foregroundStyle(message.isFromMe ? Color.white : Color.primary)
                .padding(.horizontal, 10)
                .padding(.vertical, 7)
            }
            .buttonStyle(.plain)
            .background(bubbleShape.fill(message.isFromMe ? theme : Color(.secondarySystemBackground)))
            .frame(maxWidth: 240, alignment: message.isFromMe ? .trailing : .leading)
        } else {
            VStack(alignment: .trailing, spacing: 2) {
                Text(message.text)
                    .font(.body)
                    .foregroundStyle(message.isFromMe ? Color.white : Color.primary)
                if message.editedAt != nil {
                    Text("edited")
                        .font(.caption2)
                        .foregroundStyle(message.isFromMe ? Color.white.opacity(0.75) : Color.secondary)
                }
            }
            .padding(.horizontal, 14)
            .padding(.vertical, 9)
            .background(bubbleShape.fill(message.isFromMe ? theme : Color(.secondarySystemBackground)))
            .frame(maxWidth: 300, alignment: message.isFromMe ? .trailing : .leading)
        }
    }
}

// MARK: - Typing Bubble

private struct TypingBubble: View {
    @State private var animate = false

    var body: some View {
        HStack(spacing: 4) {
            ForEach(0..<3, id: \.self) { index in
                Circle()
                    .fill(Color.secondary)
                    .frame(width: 7, height: 7)
                    .opacity(animate ? 1 : 0.3)
                    .animation(
                        .easeInOut(duration: 0.55)
                            .repeatForever(autoreverses: true)
                            .delay(Double(index) * 0.16),
                        value: animate
                    )
            }
        }
        .padding(.horizontal, 14)
        .padding(.vertical, 12)
        .background(
            UnevenRoundedRectangle(
                cornerRadii: .init(topLeading: 19, bottomLeading: 5, bottomTrailing: 19, topTrailing: 19),
                style: .continuous
            )
            .fill(Color(.secondarySystemBackground))
        )
        .frame(maxWidth: .infinity, alignment: .leading)
        .accessibilityLabel("Typing")
        .onAppear { animate = true }
    }
}

#Preview {
    NavigationStack {
        ChatView(conversationID: UUID())
    }
    .environment(ChatStore())
}
