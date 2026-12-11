#if os(iOS)
import AVFoundation
import Domain

/// Records mono AAC audio with AVAudioRecorder. Runs off the main actor.
public actor AVAudioRecordingService: AudioRecordingService {
    private let store: AudioFileStore
    private var recorder: AVAudioRecorder?
    private var fileName: String?

    public init(store: AudioFileStore) {
        self.store = store
    }

    public func prepare() async throws {
        discardCurrent()
        let session = AVAudioSession.sharedInstance()
        do {
            try session.setCategory(.playAndRecord, mode: .default, options: [.defaultToSpeaker, .allowBluetoothHFP, .allowBluetoothA2DP])
            try session.setActive(true)
        } catch {
            throw RecordingFailure.microphoneUnavailable
        }
        guard session.isInputAvailable else { throw RecordingFailure.microphoneUnavailable }

        let name = store.newFileName()
        let settings: [String: Any] = [
            AVFormatIDKey: Int(kAudioFormatMPEG4AAC),
            AVSampleRateKey: 44_100,
            AVNumberOfChannelsKey: 1,
            AVEncoderAudioQualityKey: AVAudioQuality.high.rawValue,
        ]
        do {
            let recorder = try AVAudioRecorder(url: store.url(for: name), settings: settings)
            recorder.isMeteringEnabled = true
            guard recorder.prepareToRecord() else { throw RecordingFailure.microphoneUnavailable }
            self.recorder = recorder
            self.fileName = name
        } catch let failure as RecordingFailure {
            throw failure
        } catch {
            throw RecordingFailure.recordingFailed(error.localizedDescription)
        }
    }

    public func start() async throws {
        guard let recorder, recorder.record() else { throw RecordingFailure.microphoneUnavailable }
    }

    public func currentLevel() async -> Float? {
        guard let recorder, recorder.isRecording else { return nil }
        recorder.updateMeters()
        return recorder.averagePower(forChannel: 0)
    }

    public func stop() async throws -> RecordedAudio {
        guard let recorder, let fileName else {
            throw RecordingFailure.recordingFailed("No recording in progress")
        }
        let timeRecorded = recorder.currentTime
        recorder.stop()
        self.recorder = nil
        self.fileName = nil
        deactivateSession()

        // Prefer the real length of the finished file.
        let url = store.url(for: fileName)
        var duration = timeRecorded
        if let file = try? AVAudioFile(forReading: url), file.fileFormat.sampleRate > 0 {
            duration = Double(file.length) / file.fileFormat.sampleRate
        }
        return RecordedAudio(fileName: fileName, duration: duration)
    }

    public func cancel() async {
        discardCurrent()
        deactivateSession()
    }

    public func discard(_ audio: RecordedAudio) async {
        store.delete(fileName: audio.fileName)
    }

    private func discardCurrent() {
        if let recorder {
            recorder.stop()
            recorder.deleteRecording()
        }
        recorder = nil
        fileName = nil
    }

    private func deactivateSession() {
        try? AVAudioSession.sharedInstance().setActive(false, options: .notifyOthersOnDeactivation)
    }
}
#endif
