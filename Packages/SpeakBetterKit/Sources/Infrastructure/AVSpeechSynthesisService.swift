#if os(iOS)
import AVFoundation
import Domain

/// Reads text aloud in an installed British English voice, preferring enhanced or
/// premium quality. Speech is produced on the iPhone.
public final class AVSpeechSynthesisService: NSObject, SpeechSynthesisService, AVSpeechSynthesizerDelegate, @unchecked Sendable {
    // All mutable state is touched on the main thread only.
    private let synthesizer = AVSpeechSynthesizer()
    private var continuation: CheckedContinuation<Void, Never>?

    public override init() {
        super.init()
        synthesizer.delegate = self
    }

    public func speak(_ text: String, locale: Locale, rate: SpeakingRate) async {
        await stop()
        await withCheckedContinuation { (continuation: CheckedContinuation<Void, Never>) in
            DispatchQueue.main.async {
                let session = AVAudioSession.sharedInstance()
                try? session.setCategory(.playback, mode: .spokenAudio)
                try? session.setActive(true)
                let utterance = AVSpeechUtterance(string: text)
                utterance.voice = Self.bestVoice(for: locale)
                utterance.rate = rate == .slow ? AVSpeechUtteranceDefaultSpeechRate * 0.8 : AVSpeechUtteranceDefaultSpeechRate
                self.continuation = continuation
                self.synthesizer.speak(utterance)
            }
        }
    }

    public func stop() async {
        await MainActor.run {
            if synthesizer.isSpeaking { synthesizer.stopSpeaking(at: .immediate) }
            finish()
        }
    }

    public func hasVoice(for locale: Locale) async -> Bool {
        Self.bestVoice(for: locale)?.language.hasPrefix(Self.languageCode(locale)) == true
    }

    static func languageCode(_ locale: Locale) -> String {
        locale.identifier.replacingOccurrences(of: "_", with: "-")
    }

    static func bestVoice(for locale: Locale) -> AVSpeechSynthesisVoice? {
        let code = languageCode(locale)
        let voices = AVSpeechSynthesisVoice.speechVoices().filter { $0.language == code }
        return voices.max { $0.quality.rawValue < $1.quality.rawValue } ?? AVSpeechSynthesisVoice(language: code)
    }

    private func finish() {
        continuation?.resume()
        continuation = nil
    }

    public func speechSynthesizer(_ synthesizer: AVSpeechSynthesizer, didFinish utterance: AVSpeechUtterance) {
        DispatchQueue.main.async { self.finish() }
    }

    public func speechSynthesizer(_ synthesizer: AVSpeechSynthesizer, didCancel utterance: AVSpeechUtterance) {
        DispatchQueue.main.async { self.finish() }
    }
}
#endif
