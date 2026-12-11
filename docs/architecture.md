# SpeakBetter architecture (phase 1)

This is the foundation slice from the product and architecture plan: app shell,
design system, local storage and the push-to-talk recording and transcription
pipeline.

## Modules

| Module | What it holds | Imports |
| --- | --- | --- |
| `App` (Xcode target) | `@main` app and the composition root that picks the live adapters | everything below |
| `Features` | View models (`TodayViewModel`, `PracticeSessionViewModel`, …), the `ViewModelFactory`, and the SwiftUI views for the five tabs | Domain, DesignSystem, SwiftUI |
| `DesignSystem` | Colour, spacing and layout tokens, contrast maths, shared components | SwiftUI |
| `Domain` | Entities, provider contracts, the recording state machine, speech metrics, daily plan, mastery rule, scenario catalogue | Foundation only |
| `Infrastructure` | AVFoundation recording and playback, Speech transcription, SwiftData repository, protected audio folder | Domain, Apple SDKs |

Domain imports no SwiftUI, Speech, AVFoundation, FoundationModels or SwiftData.
Features talks to the outside world only through the protocols in
`Domain/Contracts.swift`, injected through `AppDependencies`.

## MVVM

| Screen (View) | View model | Notes |
| --- | --- | --- |
| `TodayView` | `TodayViewModel` | Loads profile and sessions; plan rows, badge, recommendation |
| `PracticeView` | `PracticeViewModel` | Scenarios grouped by category |
| `PracticeSessionView` | `PracticeSessionViewModel` | Push-to-talk turn; exposes `statusText`, `showsRetry`, `speechBanner`, `report`… |
| `SessionReportView` | `SessionReportViewModel` | Formatted rows and warnings; "Not measured" when unknown |
| `LearnView` | `LearnViewModel` | LearnEnglish lessons by level and skill, done badges, road to C2 |
| `LessonDetailView` | `LessonDetailViewModel` | In-app browser, mark done with a self-rating, follow-up questions |
| `ChallengeView` | `ChallengeViewModel` | C1 to C2 challenges (nuance, idioms, register, debate) |
| `AnswerEditor` | `AnswerViewModel` → `AnswerFeedbackViewModel` | Typed answer, grammar check, corrections and polished answer |
| `MyEnglishView` | `MyEnglishLibraryViewModel` | Saved writing mistakes and expressions, saved spoken expressions, then examples (`MyEnglishViewModel`); listen and delete |
| `WritingHomeView` | `WritingHomeViewModel` | Writing tasks at the level and one above, a generated task, recent writing |
| `WritingPracticeView` | `WritingPracticeViewModel`, `WritingFeedbackViewModel`, `RewriteComparisonViewModel` | Write → feedback → save to My English → rewrite from memory → compare |
| `ShadowingView` | `ShadowingViewModel` | Improve and repeat: better wording, en-GB voice, retry through a child `PracticeSessionViewModel`, side-by-side comparison |
| `ProgressTabView` | `ProgressViewModel` | Rows ready to display; delete |

Conventions:

* **Views only lay out.** No domain types are inspected in a view to decide what to
  show; every string, number and "should this be visible" comes from the view model.
  Pure layout helpers (`AdaptiveStack`, `RecordButton`'s gesture) are allowed.
* **View models own state and behaviour**, are `@MainActor @Observable` classes when
  they change over time and plain structs when they don't, and are unit tested
  without SwiftUI.
* **Views never build services.** `RootView` creates a `ViewModelFactory` from
  `AppDependencies`; screens get their view model from it (directly or through the
  `viewModelFactory` environment value for pushed screens).
* Presentation wording for domain states lives in `Features/Copy.swift`.

## SOLID

* **Single responsibility.** `PracticeSessionViewModel` coordinates only: transitions
  come from `RecordingStateMachine`, metering from `AudioLevelMeter`, report building
  from `SessionAnalyzer`. In Infrastructure, permission (`AVMicrophonePermissionService`),
  session events (`AVAudioSessionEventSource`), recording (`AVAudioRecordingService`),
  playback (`AVAudioPlaybackService`), each speech engine and storage are separate types.
* **Open/closed.** Speech engines conform to `OnDeviceSpeechEngine`; the provider tries
  them in order and combines their states with `SpeechAvailability.combined`. Adding
  an engine (for example WhisperKit) means adding a type, not editing the provider.
  Scenarios, expressions and the metrics calculator are injected, not hard-coded.
* **Liskov substitution.** Fakes in `PreviewSupport.swift` honour the same contracts
  (including cancellation) and the same tests run against them.
* **Interface segregation.** Small contracts: `MicrophonePermissionService`,
  `AudioRecordingService`, `AudioSessionEventSource`, `AudioPlaybackService`,
  `SpeechSetupService`, `SpeechTranscriptionService`, `ProfileRepository`,
  `PracticeSessionRepository`. Each view model asks only for what it uses (for example
  `ProgressViewModel` takes just a `PracticeSessionRepository`).
* **Dependency inversion.** Features and Domain depend on those protocols; only the
  app target's composition root (`SpeakBetterApp.makeDependencies`) names concrete
  Apple adapters. Clock and calendar are injected too.

## Recording pipeline

```
idle → requestingPermission → preparing → recording → stopping → transcribing → analysing → report
          ↓                       ↓            ↓            ↓
   permissionDenied            failed        stopping     failed (too short)
                                          (interrupted)
```

* `RecordingStateMachine.transition(from:on:)` is a pure function; every rule is unit tested.
* `PracticeSessionViewModel` runs on the main actor and coordinates side effects; audio and speech
  work happen inside actors in Infrastructure.
* Letting go before the microphone is ready stops as soon as it is ready.
* Interruptions (calls, Siri, unplugged headset) stop the take and keep what was said,
  with an "interrupted" flag. A media services reset discards the take.
* Cancelling at any point drops late results using an attempt token.
* If no transcript can be produced the learner still gets a report, the audio and an
  explanation, never a made-up number.

## Transcription

`AppleSpeechRecognitionProvider` tries its engines in order:

1. `SpeechAnalyzerEngine`: `SpeechAnalyzer` + `SpeechTranscriber` (iOS 26) in `en-GB`,
   after checking `SpeechTranscriber.isAvailable`, the supported locale and
   `AssetInventory` status. The model download is offered in the UI.
2. `OnDeviceRecognizerEngine`: `SFSpeechRecognizer` with `requiresOnDeviceRecognition = true`.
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

## Reminders

Local notifications only. `ReminderPlanner` (Domain) plans the next week from the
learner's `ReminderSettings` and their last practice: one reminder a day at the
chosen time, skipped on a day already practised, and a gentle nudge instead of the
usual reminder the day after a missed day. `ReminderRefresher` (Features) runs the
planner and hands the result to `ReminderScheduler`, whose Apple adapter is
`LocalReminderScheduler`. It runs when the app opens or comes back to the front,
when settings change, and after every saved or deleted session: the factory wraps
the session store in `RemindingSessionRepository`, so practice screens don't need
to know reminders exist. Reminders stop after a week without opening the app, on
purpose. `ReminderSettingsViewModel` owns the settings screen and the notification
permission flow (explain, then ask; if refused, point to Settings).

## Wide screens and iPhone Duo

The tab bar uses `.sidebarAdaptable`, screens use `AdaptiveStack` (side by side in
regular width) and adaptive grids, and text is capped at a readable width. Nothing
depends on a Duo-only API, so the same code works when built with Xcode 26.x or 27.x.

## Not in this slice

Coaching with Foundation Models, en-GB speech synthesis, pitch and RMS analysis,
grammar and listening content, onboarding, and charts.
