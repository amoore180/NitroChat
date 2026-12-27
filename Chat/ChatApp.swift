//
//  ChatApp.swift
//  Chat
//

import SwiftUI

@main
struct ChatApp: App {
    @State private var store = ChatStore()
    @AppStorage(Preferences.accentIndexKey) private var accentIndex = 0

    var body: some Scene {
        WindowGroup {
            let theme = AccentPalette.color(accentIndex)
            RootView()
                .environment(store)
                .environment(\.theme, theme)
                .tint(theme)
        }
    }
}

struct RootView: View {
    @AppStorage(Preferences.didOnboardKey) private var didOnboard = false

    var body: some View {
        Group {
            if didOnboard {
                ConversationsView()
                    .transition(.opacity)
            } else {
                OnboardingView()
                    .transition(.opacity)
            }
        }
        .animation(.easeInOut(duration: 0.35), value: didOnboard)
    }
}
