//
//  OnboardingView.swift
//  Chat
//

import SwiftUI

struct OnboardingView: View {
    @AppStorage(Preferences.myNameKey) private var myName = ""
    @AppStorage(Preferences.accentIndexKey) private var accentIndex = 0
    @AppStorage(Preferences.didOnboardKey) private var didOnboard = false

    @FocusState private var nameFocused: Bool
    @State private var appear = false

    private var theme: Color {
        AccentPalette.color(accentIndex)
    }

    var body: some View {
        VStack(spacing: 0) {
            Spacer()

            ZStack {
                Circle()
                    .fill(theme.opacity(0.12))
                    .frame(width: 136, height: 136)
                Image(systemName: "bubble.left.and.bubble.right.fill")
                    .font(.system(size: 56, weight: .semibold))
                    .foregroundStyle(theme)
            }
            .scaleEffect(appear ? 1 : 0.6)
            .opacity(appear ? 1 : 0)

            Text("Welcome to NitroChat")
                .font(.largeTitle.bold())
                .padding(.top, 28)

            Text("Pick a name and your favorite color.\nYour messages stay on this iPhone.")
                .font(.subheadline)
                .foregroundStyle(.secondary)
                .multilineTextAlignment(.center)
                .padding(.top, 8)

            TextField("Your name", text: $myName)
                .font(.title3)
                .multilineTextAlignment(.center)
                .focused($nameFocused)
                .submitLabel(.done)
                .onSubmit { finish() }
                .padding(.vertical, 14)
                .padding(.horizontal, 18)
                .background(
                    RoundedRectangle(cornerRadius: 16, style: .continuous)
                        .fill(Color(.secondarySystemBackground))
                )
                .padding(.horizontal, 32)
                .padding(.top, 32)

            ColorDotPicker(
                colors: AccentPalette.colors,
                names: AccentPalette.names,
                selected: $accentIndex,
                size: 30
            )
            .padding(.top, 24)

            Spacer()

            Button(action: finish) {
                Text("Get Started")
                    .font(.headline)
                    .foregroundStyle(.white)
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, 16)
                    .background(
                        RoundedRectangle(cornerRadius: 16, style: .continuous)
                            .fill(theme)
                    )
            }
            .padding(.horizontal, 24)
            .padding(.bottom, 12)
        }
        .ignoresSafeArea(.keyboard, edges: .bottom)
        .tint(theme)
        .onAppear {
            withAnimation(.spring(response: 0.6, dampingFraction: 0.7)) {
                appear = true
            }
        }
    }

    private func finish() {
        let trimmed = myName.trimmingCharacters(in: .whitespacesAndNewlines)
        myName = trimmed.isEmpty ? "You" : trimmed
        didOnboard = true
    }
}

#Preview {
    OnboardingView()
}
