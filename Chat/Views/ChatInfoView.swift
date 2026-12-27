//
//  ChatInfoView.swift
//  Chat
//

import SwiftUI

struct ChatInfoView: View {
    let conversationID: UUID

    @Environment(ChatStore.self) private var store
    @Environment(\.dismiss) private var dismiss

    @State private var name = ""
    @State private var colorIndex = 0
    @State private var didLoad = false
    @State private var showClearConfirm = false
    @State private var showDeleteConfirm = false

    private var conversation: Conversation? {
        store.conversation(conversationID)
    }

    private var trimmedName: String {
        name.trimmingCharacters(in: .whitespacesAndNewlines)
    }

    var body: some View {
        NavigationStack {
            Form {
                Section {
                    VStack(spacing: 16) {
                        AvatarView(
                            name: trimmedName.isEmpty ? "?" : trimmedName,
                            colorIndex: colorIndex,
                            size: 96
                        )
                        TextField("Name", text: $name)
                            .font(.title3.weight(.semibold))
                            .multilineTextAlignment(.center)
                            .submitLabel(.done)
                            .onSubmit { save() }
                        ColorDotPicker(
                            colors: AvatarPalette.colors,
                            names: AvatarPalette.names,
                            selected: $colorIndex,
                            size: 28
                        )
                        .padding(.bottom, 4)
                    }
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, 8)
                }

                if let conversation {
                    Section("Details") {
                        LabeledContent("Messages", value: "\(conversation.messages.count)")
                        LabeledContent(
                            "Created",
                            value: conversation.createdAt.formatted(date: .abbreviated, time: .omitted)
                        )
                        Button {
                            showClearConfirm = true
                        } label: {
                            Label("Clear Messages", systemImage: "eraser")
                        }
                        .disabled(conversation.messages.isEmpty)
                    }
                }

                Section {
                    Button(role: .destructive) {
                        showDeleteConfirm = true
                    } label: {
                        Label("Delete Conversation", systemImage: "trash")
                    }
                }
            }
            .navigationTitle("Chat Info")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .confirmationAction) {
                    Button("Done") {
                        save()
                        dismiss()
                    }
                }
            }
            .confirmationDialog(
                "Clear all messages in this chat?",
                isPresented: $showClearConfirm,
                titleVisibility: .visible
            ) {
                Button("Clear Messages", role: .destructive) {
                    store.clearMessages(in: conversationID)
                }
                Button("Cancel", role: .cancel) {}
            }
            .confirmationDialog(
                "Delete this conversation?",
                isPresented: $showDeleteConfirm,
                titleVisibility: .visible
            ) {
                Button("Delete Conversation", role: .destructive) {
                    store.delete(conversationID)
                    dismiss()
                }
                Button("Cancel", role: .cancel) {}
            }
            .onChange(of: colorIndex) { _, newValue in
                guard didLoad else { return }
                store.setColor(conversationID, to: newValue)
            }
            .onAppear {
                guard !didLoad, let conversation else { return }
                didLoad = true
                name = conversation.name
                colorIndex = conversation.colorIndex
            }
        }
    }

    private func save() {
        guard !trimmedName.isEmpty else { return }
        store.rename(conversationID, to: trimmedName)
    }
}

#Preview {
    ChatInfoView(conversationID: UUID())
        .environment(ChatStore())
}
