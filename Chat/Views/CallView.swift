//
//  CallView.swift
//  Chat
//

import SwiftUI
import UIKit

struct CallView: View {
    let conversationID: UUID

    @Environment(ChatStore.self) private var store
    @Environment(\.dismiss) private var dismiss
    @Environment(\.theme) private var theme

    @State private var phase: Phase = .calling
    @State private var connectedAt: Date?
    @State private var isMuted = false
    @State private var isSpeakerOn = false
    @State private var pulse = false

    private enum Phase {
        case calling
        case connected
    }

    private var conversation: Conversation? {
        store.conversation(conversationID)
    }

    var body: some View {
        ZStack {
            Color(.systemBackground)
                .ignoresSafeArea()
            VStack(spacing: 0) {
                Spacer()
                avatarSection
                Text(conversation?.name ?? "Unknown")
                    .font(.title2.weight(.semibold))
                    .padding(.top, 26)
                statusText
                    .padding(.top, 8)
                Spacer()
                controlRow
                    .padding(.bottom, 52)
            }
        }
        .task {
            pulse = true
            try? await Task.sleep(for: .seconds(2.2))
            guard phase == .calling else { return }
            withAnimation(.spring(response: 0.45, dampingFraction: 0.8)) {
                phase = .connected
                connectedAt = Date()
            }
            UIImpactFeedbackGenerator(style: .medium).impactOccurred()
        }
    }

    private var avatarSection: some View {
        ZStack {
            if phase == .calling {
                ForEach(0..<3, id: \.self) { index in
                    Circle()
                        .stroke(theme.opacity(0.4), lineWidth: 2)
                        .frame(width: 150, height: 150)
                        .scaleEffect(pulse ? 1.5 : 1)
                        .opacity(pulse ? 0 : 0.9)
                        .animation(
                            .easeOut(duration: 1.9)
                                .repeatForever(autoreverses: false)
                                .delay(Double(index) * 0.6),
                            value: pulse
                        )
                }
            } else {
                Circle()
                    .fill(theme.opacity(0.12))
                    .frame(width: 176, height: 176)
            }
            AvatarView(
                name: conversation?.name ?? "?",
                colorIndex: conversation?.colorIndex ?? 0,
                size: 118
            )
        }
        .frame(width: 210, height: 210)
    }

    @ViewBuilder
    private var statusText: some View {
        if phase == .calling {
            Text("calling…")
                .font(.subheadline)
                .foregroundStyle(.secondary)
        } else {
            TimelineView(.periodic(from: .now, by: 1)) { context in
                Text(formatVoiceDuration(elapsed(at: context.date)))
                    .font(.title3.monospacedDigit().weight(.medium))
                    .foregroundStyle(.secondary)
            }
        }
    }

    @ViewBuilder
    private var controlRow: some View {
        if phase == .calling {
            endButton
        } else {
            HStack(spacing: 44) {
                toggleButton(
                    systemName: isMuted ? "mic.slash.fill" : "mic.fill",
                    label: "Mute",
                    isOn: isMuted
                ) {
                    isMuted.toggle()
                }
                endButton
                toggleButton(
                    systemName: "speaker.wave.2.fill",
                    label: "Speaker",
                    isOn: isSpeakerOn
                ) {
                    isSpeakerOn.toggle()
                }
            }
        }
    }

    private var endButton: some View {
        Button(action: endCall) {
            Image(systemName: "phone.down.fill")
                .font(.system(size: 26, weight: .semibold))
                .foregroundStyle(.white)
                .frame(width: 72, height: 72)
                .background(Circle().fill(Color.red))
                .shadow(color: Color.red.opacity(0.35), radius: 12, y: 6)
        }
        .accessibilityLabel("End Call")
    }

    private func toggleButton(
        systemName: String,
        label: String,
        isOn: Bool,
        action: @escaping () -> Void
    ) -> some View {
        Button(action: action) {
            VStack(spacing: 7) {
                Image(systemName: systemName)
                    .font(.system(size: 20, weight: .semibold))
                    .foregroundStyle(isOn ? Color.white : Color.primary)
                    .frame(width: 56, height: 56)
                    .background(Circle().fill(isOn ? theme : Color(.secondarySystemBackground)))
                Text(label)
                    .font(.caption2)
                    .foregroundStyle(.secondary)
            }
        }
        .buttonStyle(.plain)
        .accessibilityLabel(label)
        .accessibilityAddTraits(isOn ? .isSelected : [])
    }

    private func elapsed(at date: Date) -> Double {
        guard let connectedAt else { return 0 }
        return max(0, date.timeIntervalSince(connectedAt))
    }

    private func endCall() {
        let duration: Double
        if let connectedAt {
            duration = max(0, Date().timeIntervalSince(connectedAt))
        } else {
            duration = 0
        }
        store.logCall(duration: duration, in: conversationID)
        UIImpactFeedbackGenerator(style: .light).impactOccurred()
        dismiss()
    }
}

#Preview {
    CallView(conversationID: UUID())
        .environment(ChatStore())
}
