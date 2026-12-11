#if canImport(SwiftUI)
import SwiftUI
import DesignSystem

/// Press and hold to speak, let go to finish. VoiceOver and Switch Control users
/// activate it once to start and again to stop.
struct RecordButton: View {
    let isRecording: Bool
    let isBusy: Bool
    /// 0…1 input level for the ring.
    let level: Double
    let onPress: () -> Void
    let onRelease: () -> Void
    let onToggle: () -> Void

    /// Resets automatically when the touch ends or is cancelled (for example by a
    /// system alert or a call), so a cancelled touch still ends the recording.
    @GestureState private var isPressing = false
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    var body: some View {
        ZStack {
            Circle()
                .stroke(Color.sbAccent.opacity(0.3), lineWidth: 8)
                .scaleEffect(isRecording && !reduceMotion ? 1 + level * 0.3 : 1)
                .animation(reduceMotion ? nil : .easeOut(duration: 0.1), value: level)
            Circle()
                .fill(isRecording ? Color.sbPrimary : Color.sbAccent)
            Image(systemName: isRecording ? "waveform" : "mic.fill")
                .font(.system(size: 34, weight: .semibold))
                .foregroundStyle(isRecording ? Color.sbCanvas : Color.sbOnAccent)
        }
        .frame(width: Layout.recordButtonSize, height: Layout.recordButtonSize)
        .padding(Spacing.s)
        .contentShape(Circle())
        .opacity(isBusy ? 0.5 : 1)
        .gesture(
            DragGesture(minimumDistance: 0)
                .updating($isPressing) { _, state, _ in state = true }
        )
        .onChange(of: isPressing) { _, pressing in
            if pressing {
                if !isBusy { onPress() }
            } else {
                onRelease()
            }
        }
        .sensoryFeedback(.start, trigger: isRecording) { _, new in new }
        .sensoryFeedback(.stop, trigger: isRecording) { old, _ in old }
        .accessibilityElement()
        .accessibilityLabel(isRecording ? "Stop recording" : "Record your answer")
        .accessibilityHint("Press and hold to speak and let go to finish. With VoiceOver, double-tap to start and double-tap again to stop.")
        .accessibilityAddTraits(.isButton)
        .accessibilityAction { onToggle() }
    }
}
#endif
