//
//  VoiceRecorder.swift
//  Chat
//

import Foundation
import AVFoundation
import Observation

@MainActor
@Observable
final class VoiceRecorder {
    private(set) var isRecording = false
    private(set) var permissionDenied = false

    private(set) var playingMessageID: UUID?

    @ObservationIgnored private var recorder: AVAudioRecorder?
    @ObservationIgnored private var player: AVAudioPlayer?
    @ObservationIgnored private var recordingURL: URL?
    @ObservationIgnored private var playbackTask: Task<Void, Never>?

    // MARK: - Recording

    func startRecording() async -> Bool {
        guard await requestPermission() else {
            permissionDenied = true
            return false
        }
        let session = AVAudioSession.sharedInstance()
        do {
            try session.setCategory(.playAndRecord, mode: .default, options: [.defaultToSpeaker, .allowBluetooth])
            try session.setActive(true)
            let url = FileManager.default.temporaryDirectory
                .appendingPathComponent("voice-\(UUID().uuidString).m4a")
            let settings: [String: Any] = [
                AVFormatIDKey: Int(kAudioFormatMPEG4AAC),
                AVSampleRateKey: 44100,
                AVNumberOfChannelsKey: 1,
                AVEncoderAudioQualityKey: AVAudioQuality.medium.rawValue
            ]
            let recorder = try AVAudioRecorder(url: url, settings: settings)
            guard recorder.record() else { return false }
            self.recorder = recorder
            recordingURL = url
            isRecording = true
            return true
        } catch {
            return false
        }
    }

    func stopRecording() -> (data: Data, duration: Double)? {
        guard let recorder else { return nil }
        let duration = recorder.currentTime
        recorder.stop()
        self.recorder = nil
        isRecording = false
        defer {
            if let url = recordingURL { try? FileManager.default.removeItem(at: url) }
            recordingURL = nil
            deactivateSession()
        }
        guard duration >= 0.4,
              let url = recordingURL,
              let data = try? Data(contentsOf: url) else { return nil }
        return (data, duration)
    }

    func cancelRecording() {
        recorder?.stop()
        recorder = nil
        if let url = recordingURL { try? FileManager.default.removeItem(at: url) }
        recordingURL = nil
        isRecording = false
        deactivateSession()
    }

    // MARK: - Playback

    func togglePlayback(of data: Data, messageID: UUID) {
        if playingMessageID == messageID {
            stopPlayback()
            return
        }
        stopPlayback()
        let session = AVAudioSession.sharedInstance()
        try? session.setCategory(.playback, mode: .default)
        try? session.setActive(true)
        guard let player = try? AVAudioPlayer(data: data) else { return }
        guard player.play() else { return }
        self.player = player
        playingMessageID = messageID
        let duration = player.duration
        playbackTask = Task { [weak self] in
            try? await Task.sleep(for: .seconds(duration + 0.15))
            guard !Task.isCancelled, let self, self.playingMessageID == messageID else { return }
            self.player = nil
            self.playingMessageID = nil
        }
    }

    func stopPlayback() {
        playbackTask?.cancel()
        playbackTask = nil
        player?.stop()
        player = nil
        playingMessageID = nil
    }

    // MARK: - Session

    private func deactivateSession() {
        try? AVAudioSession.sharedInstance().setActive(false, options: .notifyOthersOnDeactivation)
    }

    private func requestPermission() async -> Bool {
        switch AVAudioApplication.shared.recordPermission {
        case .granted:
            return true
        case .denied:
            return false
        case .undetermined:
            return await withCheckedContinuation { continuation in
                AVAudioApplication.requestRecordPermission { granted in
                    continuation.resume(returning: granted)
                }
            }
        @unknown default:
            return false
        }
    }
}
