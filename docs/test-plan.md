# Requirements and their tests

Each requirement from the SpeakBetter product and architecture plan that this
first slice covers, and the tests that check it. Run them all with **⌘U** in
Xcode, or `swift test` in `Packages/SpeakBetterKit`.

Test files: `Tests/DomainTests`, `Tests/FeaturesTests`, `Tests/DesignSystemTests`,
`Tests/InfrastructureTests`.

## Navigation

| Requirement | Tests |
| --- | --- |
| Five tabs in order: Today, Practice, Learn, My English, Progress | `TabRequirementTests` |
| Practice covers small talk, social life, networking, workplace, leadership, free speech and delivery | `ScenarioRequirementTests.practiceCoversThePlansCategories`, `ScenarioCatalogueTests.everyCategoryHasAScenario` |
| Original offline prompts, including the weekend example with a follow-up question | `ScenarioRequirementTests` |
| Today recommends the next exercise, avoiding recent ones | `ScenarioCatalogueTests.recommendationSkipsRecentScenarios`, `TodayViewModelTests.recommendsSomethingNotPractisedRecently` |

## Daily routine and mastery

| Requirement | Tests |
| --- | --- |
| 5 min conversation, 3 grammar, 5 listening, 3 revision | `DailyPlanTests.standardRoutine` |
| 10-minute day: one conversation, one correction, one recall | `DailyPlanTests.shortDay` |
| The plan adapts to available time | `DailyPlanTests.planFitsAvailableTime`, `RoutineAndMasteryRequirementTests`, `TodayViewModelTests.dailyTimeChangesThePlanAndIsSaved` |
| New → guided repetition → recall → application → mastered | `MasteryTests`, `RoutineAndMasteryRequirementTests.stagesAreOrdered` |
| Mastered needs 3 correct unprompted uses in different sessions, with a later review | `MasteryTests.threeUnpromptedUsesAcrossDaysIsMastered`, `sameSessionDoesNotCountTwice`, `needsALaterReview` |
| A read-aloud is never evidence of mastery | `MasteryTests.readAloudIsNeverMastery` |
| Natural English examples from the plan | `RoutineAndMasteryRequirementTests.naturalEnglishExamplesMatchThePlan` |

## Recording state machine

| Requirement | Tests |
| --- | --- |
| Idle → permission → preparing → recording → stopping → transcribing → analysing → report | `RecordingStateMachineTests.happyPathReachesAnalysing`, `analysedProducesReport`, `PracticeSessionViewModelTests.fullTurnProducesReportAndSavesSession` |
| Every other phase/event combination is ignored | `StateMachineCoverageTests.onlyAllowedTransitionsHappen` (all 140 pairs) |
| Permission asked when needed; refusal handled; never records without it | `PracticeSessionViewModelTests.askingForPermissionWhenUndetermined`, `refusedPermissionShowsDeniedState`, `PipelineRequirementTests.refusedMicrophoneNeverStartsRecording` |
| Interruption keeps what was said, including the transcript | `PracticeSessionViewModelTests.interruptionKeepsWhatWasSaid`, `PipelineRequirementTests.lostHeadsetStopsAndKeepsTheTake` |
| Media services reset | `PipelineRequirementTests.audioServicesResetLosesTheTakeSafely` |
| Cancellation, and late results after cancelling | `PracticeSessionViewModelTests.cancelDiscardsTheRecording`, `RecordingStateMachineTests.lateResultsAfterCancelAreIgnored`, `PipelineRequirementTests.cancelledRecordingIsNotSaved` |
| Accidental taps and quick taps | `PracticeSessionViewModelTests.accidentalTapIsTooShort`, `quickTapReleasedBeforeStartStillStops` |
| Silence and noisy/quiet input produce a warning, not a score | `PipelineRequirementTests.quietInputIsFlagged`, `SpeechMetricsTests.lowLevelsAreFlaggedAsPossibleSilence` |
| Retry after a failure | `PipelineRequirementTests.canTryAgainAfterAFailure`, `RecordingStateMachineTests.canRetryAfterDenial` |
| Missing speech assets and every other transcription problem still give an honest report | `PipelineRequirementTests.everyTranscriptionProblemStillGivesAnHonestReport` (6 cases), `emptyTranscriptIsReportedAsNoSpeech` |
| en-GB speech | `PipelineRequirementTests.speechIsRecognisedInBritishEnglish`, `ProfileRequirementTests.defaultsFollowThePlan` |
| Speech model download and permission flow | `PracticeSessionViewModelTests.speechSetupUpdatesAvailability`, `PipelineRequirementTests.speechPermissionFlow` |
| VoiceOver users can start and stop without holding | `PracticeSessionViewModelTests.toggleWorksForVoiceOver` |
| Replay the original recording | `PipelineRequirementTests.replayPlaysTheLearnersOwnRecording` |

## Quality constraints

| Requirement | Tests |
| --- | --- |
| Raw transcript and audio kept separately from corrections | `QualityConstraintTests.sessionKeepsTheRawTranscriptAndAudio` |
| Never manufacture timestamps or pause counts | `SpeechMetricsTests.longPausesNeedRealTimings`, `QualityConstraintTests.partialTimingsGiveNoPauseCount` |
| Never manufacture filler counts; fillers are a lower bound | `SpeechMetricsTests.missingTranscriptGivesNoLanguageNumbers`, `QualityConstraintTests.fillerDetectionMatchesWholeWordsOnly`, `fillersAreAlwaysMarkedAsALowerBound` |
| Low-quality signals return "unavailable" or a warning | `SpeechMetricsTests.noPaceForShortRecordings`, `QualityConstraintTests.paceIsMeasuredFromFiveSeconds` |
| No CEFR level from a single recording | `ProfileRequirementTests.defaultsFollowThePlan` |

## Learn tab

| Requirement | Tests |
| --- | --- |
| LearnEnglish lessons by CEFR level and skill, at the learner's level plus one stretch level | `LearnViewModelTests.b1LearnerSeesTheirLevelThenAStretchLevel`, `skillFilterUsesThatSkillsOwnLevel`, `levelCanBeChosenByHand` |
| Lessons open at the original source, with attribution; nothing copied | `LearnViewModelTests.everyLessonLinkOpensAtItsRealSource`, `LessonDetailViewModelTests.lessonsOpenAtTheSourceWithAttribution` |
| Manual "Done" marking, shown in the list | `LessonDetailViewModelTests.markingDoneSavesTheCompletion`, `LearnViewModelTests.doneLessonsAreMarkedWithTheirDate`, `returningFromALessonPicksUpNewCompletions` |
| Listening self-ratings count towards the listening level; other lessons don't | `LessonDetailViewModelTests.aRatedListeningLessonCountsTowardsListening`, `anEasierListeningLessonDoesNotCount` |
| Follow-up questions from Apple Intelligence when available, built-in otherwise | `LessonDetailViewModelTests.withAppleIntelligenceQuestionsAreWrittenForTheLearner`, `withoutAModelTheCataloguesOwnQuestionsAreUsed`, `aFailingModelFallsBackToBuiltInQuestions` |
| Grammar check with corrections that quote the learner, never claiming "no mistakes" without a model | `AnswerViewModelTests.modelFeedbackShowsCorrectionsUpgradesAndAPolishedAnswer`, `withoutAModelTheBuiltInCheckSaysItCantJudgeGrammar` |
| Beyond C1: authentic BBC and Guardian material | `LearnViewModelTests.belowC1TheRoadToC2ShowsAuthenticBritishMaterial`, `atC1TheListMovesOnToAuthenticMaterial` |
| C1 to C2 challenges, generated or offline, always pitched at C1 or above | `ChallengeTasksTests` (8), `ChallengeViewModelTests` (4) |

## Local storage and privacy

| Requirement | Tests |
| --- | --- |
| Sessions and profile stored locally (SwiftData) | `SwiftDataRepositoryTests` (runs on macOS) |
| Newest first, no duplicates, exact round trip | `SwiftDataRepositoryTests.sessionsComeBackNewestFirstAndLimited`, `savingTwiceUpdatesInsteadOfDuplicating`, `QualityConstraintTests.sessionSurvivesStorageRoundTrip` |
| Deletion removes the audio too | `SwiftDataRepositoryTests.deletingASessionDeletesItsAudio`, `AudioFileStoreTests.deleteRemovesTheFile`, `ProgressViewModelTests.swipeToDeleteRemovesFromStorage` |
| Unsaved recordings don't pile up | `PracticeSessionViewModelTests.tooShortRecordingIsDeleted`, `PipelineRequirementTests.saveFailureStillShowsTheReportAndKeepsAudioForReplay` |
| Storage problems are explained, not hidden | `TodayViewModelTests.storageErrorsAreShown`, `storageWarningComesFromTheFactory`, `ProgressViewModelTests.emptyAndErrorStates` |

## Practice reminders

| Requirement | Tests |
| --- | --- |
| A daily reminder at a time the learner chooses | `ReminderSettingsViewModelTests.turningOnAsksPermissionThenSchedulesTheWeek`, `choosingATimeReschedules`, `timePickerDateSetsHourAndMinute` |
| Missing a day brings one friendly nudge the day after | `ReminderSettingsViewModelTests.missingADayBringsOneFriendlyNudge`, `nudgeWordingIsEncouraging` |
| Practising re-plans reminders: no reminder on a day already practised | `ReminderSettingsViewModelTests.practisingTodayCancelsTodaysReminder`, `theNudgeMovesOnAfterPractice`, `deletingASessionReplansToo` |
| Reminders and the nudge can be turned off | `ReminderSettingsViewModelTests.turningOffClearsEveryReminder`, `nudgeCanBeTurnedOff` |
| Permission is explained before asking, and refusal is handled | `ReminderSettingsViewModelTests.startsOffAndExplainsThePermissionBeforeAsking`, `refusingPermissionKeepsRemindersOff`, `turnedOffInSettingsLaterIsExplained`, `allowingInSettingsIsPickedUpWhenTheAppComesBack`, `ReminderPermissionTests.mapsSystemStatus` |
| Saving reminder settings never overwrites other profile changes | `ReminderSettingsViewModelTests.savingKeepsTheRestOfTheProfile` |

## Design system and accessibility

| Requirement | Tests |
| --- | --- |
| Brand colours from the plan | `TokenTests.brandColoursMatchThePlan` |
| Text contrast (WCAG AA) in light and dark mode | `TokenTests.textPairsMeetWCAGAAInLightMode`, `textPairsMeetWCAGAAInDarkMode` |
| Dark mode values for every colour | `DesignRequirementTests.everyColourHasADarkModeValue` |
| 44-point minimum tap targets | `TokenTests.tapTargetIsAtLeast44Points` |
| Text as well as colour for status | `CopyRequirementTests.everyQualityFlagHasTextAndAnIcon` |
| Plain-English message for every state | `CopyRequirementTests` |
| Readable on wide screens (iPhone Duo unfolded) | `DesignRequirementTests.readableWidthSuitsWideScreens` |

## MVVM and SOLID

| Rule | Tests |
| --- | --- |
| Every screen's text, numbers and visibility come from its view model | `TodayViewModelTests`, `ProgressViewModelTests`, `CatalogueViewModelTests`, `SessionReportViewModelTests`, `PracticeSessionPresentationTests` |
| Analysis is its own use case with an injectable calculator | `SessionAnalyzerTests` |
| Speech engines are combined by one rule, so new engines plug in | `SpeechAvailabilityCombinationTests` |

## Not covered by unit tests

These need a real device or UI tests and are checked by hand for now: the
SwiftUI layouts, real microphone recording, real Apple speech recognition, and
the iPhone Duo's unfolded layout. The CI build compiles all of them.

## Writing practice

| Requirement | Tests |
| --- | --- |
| Tasks at the learner's writing level, plus the next level up as stretch, including workplace writing | `WritingHomeViewModelTests.offersTasksAtTheWritingLevelAndOneAbove`, `atC2ThereIsNoStretchSection` |
| A fresh task from Apple Intelligence when it's available | `WritingHomeViewModelTests.generatesATaskWithAppleIntelligence` |
| Word count against the task length | `WritingPracticeViewModelTests.countsWordsAgainstTheTaskLength` |
| Corrections shown beside the learner's unchanged text; invented corrections dropped | `WritingPracticeViewModelTests.modelFeedbackShowsCorrectionsBesideTheOriginalAndDropsInventedOnes`, `WritingSegmentsTests` |
| Without Apple Intelligence: built-in checks, grammar marked "Not checked", result kept but not counted towards a level | `WritingPracticeViewModelTests.withoutAppleIntelligenceTheBuiltInRulesSayGrammarWasNotChecked`, `fallsBackToTheBuiltInRulesWhenTheModelFails` |
| Mistakes and expressions saved to My English, once each, with where they came from | `WritingSaveTests`, `MyEnglishEntryTests`, `SwiftDataMyEnglishRepositoryTests` |
| Rewrite from memory with hints hidden, then compare; a rewrite is assisted, so it doesn't count towards a level | `WritingRewriteTests`, `RewriteTaskTests`, `RewriteComparisonTests` |

## Improve and repeat (British voice and shadowing)

| Requirement | Tests |
| --- | --- |
| A better wording after a practice turn, from Apple Intelligence when available | `ShadowingViewModelTests.onDeviceModelWordingIsPreferred`, `ShadowingScriptTests.modelWordingComesFirstAndKeepsItsCorrections` |
| A built-in fallback that works on every iPhone, including when the model fails | `ShadowingViewModelTests.builtInRulesGiveABetterVersionWithoutAppleIntelligence`, `aFailingModelFallsBackToTheBuiltInRules`, `BritishPhrasebookTests`, `ShadowingScriptTests.builtInScriptFixesPhrasesAndAddsAQuestionBack` |
| Corrections quote the learner's own words | `BritishPhrasebookTests.findsPhrasesAndQuotesTheLearnersWords`, `matchesWholeWordsOnly` |
| Play the better version in an en-GB voice, at natural or slow speed | `ShadowingViewModelTests.listensInTheBritishVoiceAtEitherSpeed` |
| Explain when no British voice is installed | `ShadowingViewModelTests.missingBritishVoiceIsExplained` |
| Record a retry and compare it side by side (audio, wording, measurements) | `ShadowingViewModelTests.retryIsComparedSideBySide`, `playsBothAttempts`, `missedWordsAreListedAndRecordAgainResets`, `WordingMatchTests` |
| Save corrected expressions to My English, never twice | `ShadowingViewModelTests.savesCorrectionsToMyEnglishOnce`, `ExpressionLibraryTests.savingTheSameBetterWordingTwiceKeepsOne`, `StorageTests.myEnglishExpressionsPersistAndDelete` |
| Repeating after the voice is guided repetition, never mastery | `ExpressionLibraryTests.repeatingAfterTheVoiceIsGuidedRepetitionNotMastery`, `ShadowingViewModelTests.retryRecordsGuidedRepetitionOfSavedPhrases` |
| My English shows saved expressions first and reads them aloud | `MyEnglishLibraryViewModelTests` |
