# SpeakBetter architecture (phase 1)

This is the foundation slice from the product and architecture plan: app shell,
design system, local storage and the push-to-talk recording and transcription
pipeline.

## Modules

| Module | What it holds | Imports |
| --- | --- | --- |
| `App` (Xcode target) | `@main` app and the composition root that picks the live adapters | everything below |
| `Features` | `@Observable` feature models (`AppModel`, `RecordingModel`) and the SwiftUI screens for the five tabs | Domain, DesignSystem, SwiftUI |
| `DesignSystem` | Colour, spacing and layout tokens, contrast maths, shared components | SwiftUI |
| `Domain` | Entities, provider contracts, the recording state machine, speech metrics, daily plan, mastery rule, scenario catalogue | Foundation only |
| `Infrastructure` | AVFoundation recording and playback, Speech transcription, SwiftData repository, protected audio folder | Domain, Apple SDKs |

Domain imports no SwiftUI, Speech, AVFoundation, FoundationModels or SwiftData.
Features talks to the outside world only through the protocols in
`Domain/Contracts.swift`, injected through `AppDependencies`.

## Recording pipeline

```
idle → requestingPermission → preparing → recording → stopping → transcribing → analysing → report
          ↓                       ↓            ↓            ↓
   permissionDenied            failed        stopping     failed (too short)
                                          (interrupted)
```

* `RecordingStateMachine.transition(from:on:)` is a pure function; every rule is unit tested.
* `RecordingModel` runs on the main actor and performs side effects; audio and speech
  work happen inside actors in Infrastructure.
* Letting go before the microphone is ready stops as soon as it is ready.
* Interruptions (calls, Siri, unplugged headset) stop the take and keep what was said,
  with an "interrupted" flag. A media services reset discards the take.
* Cancelling at any point drops late results using an attempt token.
* If no transcript can be produced the learner still gets a report, the audio and an
  explanation, never a made-up number.

## Transcription

`AppleSpeechRecognitionProvider` tries, in order:

1. `SpeechAnalyzer` + `SpeechTranscriber` (iOS 26) in `en-GB`, after checking
   `SpeechTranscriber.isAvailable`, the supported locale and `AssetInventory` status.
   The model download is offered in the UI.
2. `SFSpeechRecognizer` with `requiresOnDeviceRecognition = true`.
3. Otherwise a clear reason (`TranscriptionIssue`). Audio is never sent to a server.

## Metrics

`SpeechMetricsCalculator` reports duration, word count, pace, fillers present in the
transcript and long pauses. Each is `nil` when it cannot be measured honestly (too
short, no transcript, no timings). Quality flags explain why.

## Storage

SwiftData (`PracticeSessionRecord`, `LearningProfileRecord`) keeps a few indexed
columns plus the domain value as JSON. No CloudKit. Audio files live in
`Application Support/Recordings` with `completeUnlessOpen` data protection, and are
deleted with their session.

## Wide screens and iPhone Duo

The tab bar uses `.sidebarAdaptable`, screens use `AdaptiveStack` (side by side in
regular width) and adaptive grids, and text is capped at a readable width. Nothing
depends on a Duo-only API, so the same code works when built with Xcode 26.x or 27.x.

## Not in this slice

Coaching with Foundation Models, en-GB speech synthesis, pitch and RMS analysis,
grammar and listening content, onboarding, charts and reminders.
