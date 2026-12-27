//
//  SettingsView.swift
//  Chat
//

import SwiftUI

struct SettingsView: View {
    @Environment(\.dismiss) private var dismiss

    @AppStorage(Preferences.myNameKey) private var myName = ""
    @AppStorage(Preferences.accentIndexKey) private var accentIndex = 0

    var body: some View {
        NavigationStack {
            Form {
                Section("Your Name") {
                    TextField("Your name", text: $myName)
                }
                Section("Accent Color") {
                    ColorDotPicker(
                        colors: AccentPalette.colors,
                        names: AccentPalette.names,
                        selected: $accentIndex,
                        size: 32
                    )
                    .padding(.vertical, 6)
                }
                Section {
                    LabeledContent("Version", value: "1.0")
                } footer: {
                    Text("NitroChat works entirely on this iPhone — conversations, photos, voice messages and replies never leave your device.")
                }
            }
            .navigationTitle("Settings")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .confirmationAction) {
                    Button("Done") { dismiss() }
                }
            }
        }
    }
}

#Preview {
    SettingsView()
}
