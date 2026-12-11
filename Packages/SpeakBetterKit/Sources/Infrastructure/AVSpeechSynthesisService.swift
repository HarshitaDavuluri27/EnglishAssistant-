#if os(iOS)
import AVFoundation
import Domain

/// Reads text aloud in an installed British English voice, preferring enhanced or
/// premium quality. Speech is produced on the iPhone.
///
/// Isolated to the main actor: the synthesizer and the caller waiting on the current
/// utterance are only touched there, so the compiler checks it instead of a comment.
@MainActor
public final class AVSpeechSynthesisService: SpeechSynthesisService {
    private let synthesizer = AVSpeechSynthesizer()
    private let delegate: SynthesizerDelegate
    private var listener: Task<Void, Never>?
    /// Utterances handed to the synthesizer whose finish or cancel hasn't arrived yet.
    /// Holding them keeps each one's identity unique until its own end event is handled.
    private var inFlight: [ObjectIdentifier: AVSpeechUtterance] = [:]
    /// The caller waiting for the current utterance to end.
    private var waiting: (utterance: ObjectIdentifier, continuation: CheckedContinuation<Void, Never>)?

    public init() {
        let (ended, sink) = AsyncStream.makeStream(of: ObjectIdentifier.self)
        delegate = SynthesizerDelegate(ended: sink)
        synthesizer.delegate = delegate
        listener = Task { [weak self] in
            for await utterance in ended {
                self?.utteranceEnded(utterance)
            }
        }
    }

    deinit {
        listener?.cancel()
    }

    public func speak(_ text: String, locale: Locale, rate: SpeakingRate) async {
        stopSpeaking()
        let session = AVAudioSession.sharedInstance()
        try? session.setCategory(.playback, mode: .spokenAudio)
        try? session.setActive(true)
        let utterance = AVSpeechUtterance(string: text)
        utterance.voice = Self.bestVoice(for: locale)
        utterance.rate = rate == .slow ? AVSpeechUtteranceDefaultSpeechRate * 0.8 : AVSpeechUtteranceDefaultSpeechRate
        let id = ObjectIdentifier(utterance)
        inFlight[id] = utterance
        // The body runs synchronously on the main actor, so nothing can slip in
        // between stopping the old utterance and registering this caller.
        await withCheckedContinuation { (continuation: CheckedContinuation<Void, Never>) in
            waiting = (id, continuation)
            synthesizer.speak(utterance)
        }
    }

    public func stop() async {
        stopSpeaking()
    }

    public func hasVoice(for locale: Locale) async -> Bool {
        Self.bestVoice(for: locale)?.language.hasPrefix(Self.languageCode(locale)) == true
    }

    nonisolated static func languageCode(_ locale: Locale) -> String {
        locale.identifier.replacingOccurrences(of: "_", with: "-")
    }

    static func bestVoice(for locale: Locale) -> AVSpeechSynthesisVoice? {
        let code = languageCode(locale)
        let voices = AVSpeechSynthesisVoice.speechVoices().filter { $0.language == code }
        return voices.max { $0.quality.rawValue < $1.quality.rawValue } ?? AVSpeechSynthesisVoice(language: code)
    }

    /// Stops any speech and releases whoever was waiting on it.
    private func stopSpeaking() {
        synthesizer.stopSpeaking(at: .immediate)
        resumeWaiting()
    }

    /// The synthesizer reports the end of an utterance some time after it happens.
    /// A late cancel for an utterance that was replaced must not end the new one.
    private func utteranceEnded(_ id: ObjectIdentifier) {
        inFlight[id] = nil
        if waiting?.utterance == id { resumeWaiting() }
    }

    private func resumeWaiting() {
        guard let waiting else { return }
        self.waiting = nil
        waiting.continuation.resume()
    }
}

/// Forwards the synthesizer's end-of-utterance callbacks, which can arrive on any
/// thread, into an ordered stream that the service reads on the main actor.
private final class SynthesizerDelegate: NSObject, AVSpeechSynthesizerDelegate, Sendable {
    private let ended: AsyncStream<ObjectIdentifier>.Continuation

    init(ended: AsyncStream<ObjectIdentifier>.Continuation) {
        self.ended = ended
    }

    deinit {
        ended.finish()
    }

    func speechSynthesizer(_ synthesizer: AVSpeechSynthesizer, didFinish utterance: AVSpeechUtterance) {
        ended.yield(ObjectIdentifier(utterance))
    }

    func speechSynthesizer(_ synthesizer: AVSpeechSynthesizer, didCancel utterance: AVSpeechUtterance) {
        ended.yield(ObjectIdentifier(utterance))
    }
}
#endif
