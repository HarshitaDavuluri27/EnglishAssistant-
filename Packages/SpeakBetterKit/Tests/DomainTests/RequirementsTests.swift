import Foundation
import Testing
@testable import Domain

// Tests named after the requirements in the SpeakBetter product and architecture plan.

@Suite("Plan: recording state machine covers every phase and event")
struct StateMachineCoverageTests {
    static let now = Date(timeIntervalSince1970: 0)
    static let audio = RecordedAudio(fileName: "a.m4a", duration: 5)
    static let transcript = Transcript(text: "Hello", localeIdentifier: "en-GB", engine: .fake)
    static let report = SessionReport(scenarioID: "s", startedAt: now, audio: audio, transcript: transcript,
                                      transcriptionIssue: nil, metrics: SpeechMetrics(duration: 5))

    static let phases: [(String, RecordingPhase)] = [
        ("idle", .idle),
        ("requestingPermission", .requestingPermission),
        ("permissionDenied", .permissionDenied),
        ("preparing", .preparing),
        ("recording", .recording(startedAt: now)),
        ("stopping", .stopping),
        ("transcribing", .transcribing(audio)),
        ("analysing", .analysing(audio, .transcript(transcript))),
        ("report", .report(report)),
        ("failed", .failed(.microphoneUnavailable)),
    ]

    static let events: [(String, RecordingEvent)] = [
        ("startRequested", .startRequested),
        ("permissionGranted", .permissionGranted),
        ("permissionDenied", .permissionDenied),
        ("prepared", .prepared(at: now)),
        ("prepareFailed", .prepareFailed(.microphoneUnavailable)),
        ("stopRequested", .stopRequested),
        ("interrupted", .interrupted),
        ("recordingFailed", .recordingFailed(.audioServicesReset)),
        ("captured", .captured(audio)),
        ("transcribed", .transcribed(transcript)),
        ("transcriptionUnavailable", .transcriptionUnavailable(.engineUnavailable)),
        ("analysed", .analysed(report)),
        ("cancelRequested", .cancelRequested),
        ("reset", .reset),
    ]

    /// Every allowed (phase, event) pair. Anything else must be ignored.
    static let allowed: Set<String> = [
        "idle+startRequested", "permissionDenied+startRequested", "failed+startRequested", "report+startRequested",
        "requestingPermission+permissionGranted", "requestingPermission+permissionDenied",
        "preparing+prepared", "preparing+prepareFailed",
        "recording+stopRequested", "recording+interrupted", "recording+recordingFailed",
        "stopping+recordingFailed", "stopping+captured",
        "transcribing+transcribed", "transcribing+transcriptionUnavailable",
        "analysing+analysed",
        "requestingPermission+cancelRequested", "preparing+cancelRequested", "recording+cancelRequested",
        "stopping+cancelRequested", "transcribing+cancelRequested", "analysing+cancelRequested",
        "report+reset", "failed+reset", "permissionDenied+reset",
    ]

    @Test func onlyAllowedTransitionsHappen() {
        for (phaseName, phase) in Self.phases {
            for (eventName, event) in Self.events {
                let key = "\(phaseName)+\(eventName)"
                let next = RecordingStateMachine.transition(from: phase, on: event)
                if Self.allowed.contains(key) {
                    #expect(next != nil, "\(key) should be allowed")
                } else {
                    #expect(next == nil, "\(key) should be ignored")
                }
            }
        }
    }

    @Test func phaseFlags() {
        #expect(RecordingPhase.recording(startedAt: Self.now).isRecording)
        #expect(!RecordingPhase.idle.isActive)
        #expect(RecordingPhase.transcribing(Self.audio).isActive)
        #expect(!RecordingPhase.report(Self.report).isActive)
    }

    @Test func recordingExactlyAtTheMinimumIsKept() {
        let audio = RecordedAudio(fileName: "a", duration: RecordingStateMachine.minimumDuration)
        #expect(RecordingStateMachine.transition(from: .stopping, on: .captured(audio)) == .transcribing(audio))
    }
}

@Suite("Plan: retain raw transcript and audio, never manufacture numbers")
struct QualityConstraintTests {
    let calculator = SpeechMetricsCalculator()

    @Test func sessionKeepsTheRawTranscriptAndAudio() {
        let audio = RecordedAudio(fileName: "take.m4a", duration: 9, levelSamples: [-20])
        let transcript = Transcript(text: "We discussed about the issue.", localeIdentifier: "en-GB", engine: .speechAnalyzer)
        let report = SessionReport(scenarioID: "workplace.update", startedAt: Date(), audio: audio, transcript: transcript,
                                   transcriptionIssue: nil, metrics: calculator.metrics(for: audio, transcript: transcript))
        let session = PracticeSession(report: report)
        #expect(session.transcript?.text == "We discussed about the issue.")
        #expect(session.audio.fileName == "take.m4a")
        #expect(session.id == report.id)
        #expect(session.transcript?.engine == .speechAnalyzer)
    }

    @Test func sessionSurvivesStorageRoundTrip() throws {
        let session = PracticeSession(
            scenarioID: "smalltalk.weekend", startedAt: Date(timeIntervalSince1970: 1_700_000_000),
            audio: RecordedAudio(fileName: "a.m4a", duration: 12, levelSamples: [-30, -25], wasInterrupted: true),
            transcript: Transcript(text: "Hi", segments: [TranscriptSegment(text: "Hi", start: 0.2, end: 0.6)], localeIdentifier: "en-GB", engine: .onDeviceRecognizer),
            transcriptionIssue: nil,
            metrics: SpeechMetrics(duration: 12, wordCount: 1, flags: [.fewWords, .interrupted])
        )
        let decoded = try JSONDecoder().decode(PracticeSession.self, from: JSONEncoder().encode(session))
        #expect(decoded == session)
    }

    @Test func transcriptionIssueSurvivesStorageRoundTrip() throws {
        for issue: TranscriptionIssue in [.unsupportedLocale, .assetsNotInstalled, .permissionDenied, .permissionNeeded, .engineUnavailable, .noSpeechDetected, .failed("x")] {
            let decoded = try JSONDecoder().decode(TranscriptionIssue.self, from: JSONEncoder().encode(issue))
            #expect(decoded == issue)
        }
    }

    @Test func partialTimingsGiveNoPauseCount() {
        let audio = RecordedAudio(fileName: "a", duration: 10)
        let segments = [TranscriptSegment(text: "a", start: 0, end: 1), TranscriptSegment(text: "b")]
        let t = Transcript(text: "a b", segments: segments, localeIdentifier: "en-GB", engine: .fake)
        #expect(calculator.metrics(for: audio, transcript: t).longPauseCount == nil)
    }

    @Test func pauseJustUnderTheThresholdIsNotCounted() {
        let audio = RecordedAudio(fileName: "a", duration: 10)
        let segments = [TranscriptSegment(text: "a", start: 0, end: 1), TranscriptSegment(text: "b", start: 1.99, end: 3)]
        let t = Transcript(text: "a b", segments: segments, localeIdentifier: "en-GB", engine: .fake)
        #expect(calculator.metrics(for: audio, transcript: t).longPauseCount == 0)
    }

    @Test func fillerDetectionMatchesWholeWordsOnly() {
        // "summer", "umbrella" and "error" contain filler letters but are not fillers.
        #expect(SpeechMetricsCalculator.words(in: "Um, the summer umbrella, er, error").filter {
            SpeechMetricsCalculator.fillerWords.contains($0)
        } == ["um", "er"])
    }

    @Test func paceIsMeasuredFromFiveSeconds() {
        let words = Array(repeating: "word", count: 10).joined(separator: " ")
        let t = Transcript(text: words, localeIdentifier: "en-GB", engine: .fake)
        #expect(calculator.metrics(for: RecordedAudio(fileName: "a", duration: 4.9), transcript: t).wordsPerMinute == nil)
        #expect(calculator.metrics(for: RecordedAudio(fileName: "a", duration: 5), transcript: t).wordsPerMinute == 120)
    }

    @Test func silenceNeedsEverySampleToBeQuiet() {
        let loudOnce = RecordedAudio(fileName: "a", duration: 8, levelSamples: [-70, -20, -70])
        #expect(!calculator.metrics(for: loudOnce, transcript: nil).flags.contains(.possibleSilence))
    }

    @Test func fillersAreAlwaysMarkedAsALowerBound() {
        let t = Transcript(text: "I think we should go", localeIdentifier: "en-GB", engine: .fake)
        let m = calculator.metrics(for: RecordedAudio(fileName: "a", duration: 10), transcript: t)
        #expect(m.transcribedFillerCount == 0)
        #expect(m.flags.contains(.fillersMayBeUndercounted))
    }
}

@Suite("Plan: learner profile and British English")
struct ProfileRequirementTests {
    @Test func defaultsFollowThePlan() {
        let profile = LearningProfile.default
        #expect(profile.speechLocale.identifier == "en-GB")
        #expect(profile.dailyMinutes == DailyPlanBuilder.standardMinutes)
        #expect(profile.levelEstimate == nil, "Never show a CEFR level before there is evidence")
        #expect(!profile.hasCompletedOnboarding)
    }

    @Test func profileSurvivesStorageRoundTrip() throws {
        var profile = LearningProfile.default
        profile.goals = [.networking, .leadership]
        profile.levelEstimate = .b2
        profile.weakAreas = [.fluency]
        let decoded = try JSONDecoder().decode(LearningProfile.self, from: JSONEncoder().encode(profile))
        #expect(decoded == profile)
    }

    @Test func cefrLevelsAreOrdered() {
        #expect(CEFRLevel.allCases.sorted() == [.a1, .a2, .b1, .b2, .c1, .c2])
        #expect(CEFRLevel.b2 < .c1)
    }
}

@Suite("Plan: Practice tab categories and original prompts")
struct ScenarioRequirementTests {
    @Test func practiceCoversThePlansCategories() {
        // The plan's categories, plus British life (cultural situations) and C1 to C2 challenges.
        #expect(ScenarioCategory.allCases.map(\.title) == [
            "Small talk", "British life", "Social life", "Networking", "Workplace", "Leadership",
            "C1 to C2 challenges", "Free speech", "Delivery",
        ])
    }

    @Test func everyScenarioIsComplete() {
        for scenario in ScenarioCatalogue.all {
            #expect(!scenario.prompt.isEmpty && !scenario.tip.isEmpty && !scenario.title.isEmpty, "\(scenario.id)")
            #expect(scenario.suggestedSeconds > 0)
            #expect(scenario.id.contains("."), "ids are namespaced: \(scenario.id)")
        }
    }

    @Test func everyCategoryHasAnIconAndSummary() {
        for category in ScenarioCategory.allCases {
            #expect(!category.symbolName.isEmpty && !category.summary.isEmpty)
        }
    }

    @Test func lookupById() {
        #expect(ScenarioCatalogue.scenario(id: "smalltalk.weekend")?.category == .smallTalk)
        #expect(ScenarioCatalogue.scenario(id: "missing") == nil)
    }

    @Test func recommendationFallsBackWhenEverythingWasPractisedRecently() {
        let all = ScenarioCatalogue.all.map(\.id)
        #expect(ScenarioCatalogue.recommended(recentScenarioIDs: all) == ScenarioCatalogue.all[0])
    }

    @Test func weekendExampleFromThePlanExists() {
        // "A colleague asks about your weekend. You answer, then ask a follow-up question."
        let weekend = ScenarioCatalogue.scenario(id: "smalltalk.weekend")
        #expect(weekend?.prompt.contains("weekend") == true)
        #expect(weekend?.tip.contains("follow-up") == true)
    }
}

@Suite("Plan: daily routine and mastery rules")
struct RoutineAndMasteryRequirementTests {
    @Test func extraTimeGoesToSpeaking() {
        let plan = DailyPlanBuilder.plan(availableMinutes: 20)
        #expect(plan.first == PlanItem(.conversation, minutes: 9))
    }

    @Test func middleLengthDayKeepsSpeakingGrammarAndRevision() {
        let plan = DailyPlanBuilder.plan(availableMinutes: 12)
        #expect(plan.map(\.activity) == [.conversation, .grammar, .expressionRevision])
    }

    @Test func everyDayStartsWithConversation() {
        for minutes in 1...45 {
            #expect(DailyPlanBuilder.plan(availableMinutes: minutes).first?.activity == .conversation)
        }
    }

    @Test func stagesAreOrdered() {
        #expect(MasteryStage.allCases.sorted() == [.new, .guidedRepetition, .independentRecall, .application, .mastered])
    }

    @Test func incorrectRecallStaysInRepetition() {
        let use = ExpressionUse(sessionID: UUID(), date: Date(), mode: .recall, wasCorrect: false)
        #expect(MasteryEvaluator().stage(for: [use]) == .guidedRepetition)
    }

    @Test func savedExpressionReportsItsStage() {
        var expression = SavedExpression(original: "I have a doubt.", alternative: "I've got a question.", explanation: "")
        #expect(expression.stage == .new)
        expression.uses.append(ExpressionUse(sessionID: UUID(), date: Date(), mode: .unprompted, wasCorrect: true))
        #expect(expression.stage == .application)
    }

    @Test func naturalEnglishExamplesMatchThePlan() {
        let pairs = NaturalEnglishExamples.all.map { "\($0.original) → \($0.alternative)" }
        #expect(pairs == [
            "I have a doubt. → I've got a question.",
            "I was in an assumption that… → I was under the impression that…",
            "I will check and tell you. → I'll have a look and get back to you.",
            "We discussed about the issue. → We discussed the issue.",
        ])
        #expect(NaturalEnglishExamples.all.allSatisfy { !$0.explanation.isEmpty })
    }
}
