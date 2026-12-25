import AVFoundation

/// Records 16 kHz mono from the default microphone, straight to a file.
@MainActor final class Recorder: NSObject, AVAudioRecorderDelegate {
    private var recorder: AVAudioRecorder?
    private(set) var file: URL?
    /// Called if macOS stops the recording by itself. What was said so far is in the file.
    var onStopped: () -> Void = {}

    static var allowed: Bool { AVCaptureDevice.authorizationStatus(for: .audio) == .authorized }

    /// False if macOS wouldn't start it, usually because there is no microphone.
    func start(_ file: URL) -> Bool {
        guard AVCaptureDevice.default(for: .audio) != nil else { return false }
        let r = try? AVAudioRecorder(url: file, settings: [
            AVFormatIDKey: kAudioFormatLinearPCM, AVSampleRateKey: 16000, AVNumberOfChannelsKey: 1,
            AVLinearPCMBitDepthKey: 16, AVLinearPCMIsFloatKey: false, AVLinearPCMIsBigEndianKey: false,
        ])
        r?.isMeteringEnabled = true
        r?.delegate = self
        guard let r, r.record() else {
            try? FileManager.default.removeItem(at: file)
            return false
        }
        recorder = r
        self.file = file
        return true
    }

    /// Stops and hands back the finished file.
    func stop() -> URL? {
        let r = recorder
        recorder = nil // first, so the delegate knows this was us
        r?.stop()
        defer { file = nil }
        return file
    }

    var seconds: Double { recorder?.currentTime ?? 0 }

    /// Loudest recent sample, 0 to 1.
    var level: Double {
        guard let recorder else { return 0 }
        recorder.updateMeters()
        return pow(10, Double(recorder.peakPower(forChannel: 0)) / 20)
    }

    nonisolated func audioRecorderDidFinishRecording(_ r: AVAudioRecorder, successfully flag: Bool) {
        let finished = ObjectIdentifier(r)
        Task { @MainActor in
            if let recorder = self.recorder, ObjectIdentifier(recorder) == finished { self.onStopped() }
        }
    }
}
