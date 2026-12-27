//
//  NewConversationView.swift
//  Chat
//

import SwiftUI

struct NewConversationView: View {
    let onCreate: (UUID) -> Void

    @Environment(ChatStore.self) private var store
    @Environment(\.dismiss) private var dismiss
    @Environment(\.theme) private var theme

    @State private var name = ""
    @State private var selectedColor = Int.random(in: 0..<AvatarPalette.colors.count)
    @FocusState private var nameFocused: Bool

    private var trimmedName: String {
        name.trimmingCharacters(in: .whitespacesAndNewlines)
    }

    var body: some View {
        NavigationStack {
            VStack(spacing: 24) {
                AvatarView(name: trimmedName.isEmpty ? "?" : trimmedName, colorIndex: selectedColor, size: 88)
                    .padding(.top, 16)

                TextField("Name", text: $name)
                    .font(.title3)
                    .multilineTextAlignment(.center)
                    .focused($nameFocused)
                    .submitLabel(.done)
                    .onSubmit {
                        if !trimmedName.isEmpty { create() }
                    }
                    .padding(.vertical, 14)
                    .padding(.horizontal, 18)
                    .background(
                        RoundedRectangle(cornerRadius: 16, style: .continuous)
                            .fill(Color(.secondarySystemBackground))
                    )
                    .padding(.horizontal, 24)

                ColorDotPicker(
                    colors: AvatarPalette.colors,
                    names: AvatarPalette.names,
                    selected: $selectedColor,
                    size: 30
                )

                Spacer()

                Button(action: create) {
                    Text("Start Chat")
                        .font(.headline)
                        .foregroundStyle(.white)
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, 16)
                        .background(
                            RoundedRectangle(cornerRadius: 16, style: .continuous)
                                .fill(trimmedName.isEmpty ? Color(.systemGray3) : theme)
                        )
                }
                .disabled(trimmedName.isEmpty)
                .padding(.horizontal, 24)
                .padding(.bottom, 8)
            }
            .navigationTitle("New Chat")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Cancel") { dismiss() }
                }
            }
            .onAppear { nameFocused = true }
        }
    }

    private func create() {
        guard !trimmedName.isEmpty else { return }
        let id = store.addConversation(name: trimmedName, colorIndex: selectedColor)
        onCreate(id)
    }
}

#Preview {
    NewConversationView { _ in }
        .environment(ChatStore())
}
