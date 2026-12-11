// Typed keys for every piece of text the screens show. The English wording lives in
// Resources/en.lproj/Localizable.strings; add a language by adding its .lproj folder.
// Generated from the strings that used to be written inline; keep keys in step with the file.

import Foundation

public enum Strings {
    public enum AppDependencies {
        public static var morningYesIWentTo: String { L10n.text("appDependencies.morningYesIWentTo") }
    }
    public enum Challenge {
        public static var alwaysHereToAnswerAloud: String { L10n.text("challenge.alwaysHereToAnswerAloud") }
        public static var answerAloud: String { L10n.text("challenge.answerAloud") }
        public static var anyText: String { L10n.text("challenge.anyText") }
        public static var classicChallenges: String { L10n.text("challenge.classicChallenges") }
        public static var kind: String { L10n.text("challenge.kind") }
        public static var makingAChallengeForYou: String { L10n.text("challenge.makingAChallengeForYou") }
        public static var newChallenge: String { L10n.text("challenge.newChallenge") }
        public static var orWriteYourAnswer: String { L10n.text("challenge.orWriteYourAnswer") }
        public static var phrasesThatCouldHelp: String { L10n.text("challenge.phrasesThatCouldHelp") }
        public static var roadToC2: String { L10n.text("challenge.roadToC2") }
        public static var youllGetGrammarCorrectionsAnd: String { L10n.text("challenge.youllGetGrammarCorrectionsAnd") }
    }
    public enum Coaching {
        public static var aReplyThatKeepsIt: String { L10n.text("coaching.aReplyThatKeepsIt") }
        public static var conversation: String { L10n.text("coaching.conversation") }
        public static var didYourAnswerGiveThem: String { L10n.text("coaching.didYourAnswerGiveThem") }
        public static var feedbackByAppleIntelligenceOn: String { L10n.text("coaching.feedbackByAppleIntelligenceOn") }
        public static var feedbackFromSpeakbettersBuiltIn: String { L10n.text("coaching.feedbackFromSpeakbettersBuiltIn") }
        public static var grammarAndWordChoice: String { L10n.text("coaching.grammarAndWordChoice") }
        public static func insteadOfTry(_ original: Any, _ upgrade: Any) -> String { L10n.text("coaching.insteadOfTry", original, upgrade) }
        public static func keepingTheConversationGoing(_ title: Any) -> String { L10n.text("coaching.keepingTheConversationGoing", title) }
        public static var lookingAtHowTheConversation: String { L10n.text("coaching.lookingAtHowTheConversation") }
        public static func n1QuestionBack(_ questionsAsked: Any) -> String { L10n.text("coaching.n1QuestionBack", questionsAsked) }
        public static var n1SpecificDetail: String { L10n.text("coaching.n1SpecificDetail") }
        public static func nextTry(_ retryFocus: Any) -> String { L10n.text("coaching.nextTry", retryFocus) }
        public static var noQuestionsBackToThem: String { L10n.text("coaching.noQuestionsBackToThem") }
        public static func questionsBack(_ count: Any) -> String { L10n.text("coaching.questionsBack", count) }
        public static func specificDetails(_ detailCount: Any) -> String { L10n.text("coaching.specificDetails", detailCount) }
        public static func theFeedbackCouldntBeSaved(_ localizedDescription: Any) -> String { L10n.text("coaching.theFeedbackCouldntBeSaved", localizedDescription) }
        public static var theresNoTranscriptThisTime: String { L10n.text("coaching.theresNoTranscriptThisTime") }
        public static func tryToUseNextTime(_ focus: Any) -> String { L10n.text("coaching.tryToUseNextTime", focus) }
        public static func youSaid(_ quote: Any) -> String { L10n.text("coaching.youSaid", quote) }
        public static func youUsed(_ focus: Any) -> String { L10n.text("coaching.youUsed", focus) }
        public static var yourAnswerCouldntBeChecked: String { L10n.text("coaching.yourAnswerCouldntBeChecked") }
        public static var yourAnswerPolished: String { L10n.text("coaching.yourAnswerPolished") }
        public static var yourEnglish: String { L10n.text("coaching.yourEnglish") }
    }
    public enum Learn {
        public static var aNewChallengeCouldntBe: String { L10n.text("learn.aNewChallengeCouldntBe") }
        public static func aboutMinutes(_ title: Any, _ title2: Any, _ minutes: Any) -> String { L10n.text("learn.aboutMinutes", title, title2, minutes) }
        public static var answersTheQuestion: String { L10n.text("learn.answersTheQuestion") }
        public static var appleIntelligenceIsStillGetting: String { L10n.text("learn.appleIntelligenceIsStillGetting") }
        public static var appleIntelligenceIsntAvailableRight: String { L10n.text("learn.appleIntelligenceIsntAvailableRight") }
        public static var authenticBritishMaterial: String { L10n.text("learn.authenticBritishMaterial") }
        public static var authenticBritishMaterialC2: String { L10n.text("learn.authenticBritishMaterialC2") }
        public static var builtInCheckLengthAnd: String { L10n.text("learn.builtInCheckLengthAnd") }
        public static var c1ToC2Challenges: String { L10n.text("learn.c1ToC2Challenges") }
        public static var checkedByAppleIntelligenceOn: String { L10n.text("learn.checkedByAppleIntelligenceOn") }
        public static var doesntQuiteAnswerTheQuestion: String { L10n.text("learn.doesntQuiteAnswerTheQuestion") }
        public static func done(_ date: Any) -> String { L10n.text("learn.done", date) }
        public static func doneTimesLast(_ count: Any, _ date: Any) -> String { L10n.text("learn.doneTimesLast", count, date) }
        public static func focus(_ focus: Any) -> String { L10n.text("learn.focus", focus) }
        public static var followUpQuestionsCouldntBe: String { L10n.text("learn.followUpQuestionsCouldntBe") }
        public static var freshTasksOnNuanceIdioms: String { L10n.text("learn.freshTasksOnNuanceIdioms") }
        public static var fromSpeakbettersOwnChallenges: String { L10n.text("learn.fromSpeakbettersOwnChallenges") }
        public static var howDidTheExercisesGo: String { L10n.text("learn.howDidTheExercisesGo") }
        public static var howMuchDidYouUnderstand: String { L10n.text("learn.howMuchDidYouUnderstand") }
        public static var learnenglishLessonsMatchedToWhere: String { L10n.text("learn.learnenglishLessonsMatchedToWhere") }
        public static var learnenglishStopsAtC1Real: String { L10n.text("learn.learnenglishStopsAtC1Real") }
        public static var learnenglishStopsAtC1These: String { L10n.text("learn.learnenglishStopsAtC1These") }
        public static var lessonsOpenOnLearnenglishFrom: String { L10n.text("learn.lessonsOpenOnLearnenglishFrom") }
        public static var lessonsToKeepSharpWhile: String { L10n.text("learn.lessonsToKeepSharpWhile") }
        public static func level(_ rawValue: Any) -> String { L10n.text("learn.level", rawValue) }
        public static func levelYours(_ rawValue: Any) -> String { L10n.text("learn.levelYours", rawValue) }
        public static func markedDoneButYourListening(_ localizedDescription: Any) -> String { L10n.text("learn.markedDoneButYourListening", localizedDescription) }
        public static func min(_ rawValue: Any, _ title: Any, _ minutes: Any) -> String { L10n.text("learn.min", rawValue, title, minutes) }
        public static func myLevel(_ rawValue: Any) -> String { L10n.text("learn.myLevel", rawValue) }
        public static var n1Word: String { L10n.text("learn.n1Word") }
        public static var newChallengeFromAppleIntelligence: String { L10n.text("learn.newChallengeFromAppleIntelligence") }
        public static var noGrammarMistakesFoundNicely: String { L10n.text("learn.noGrammarMistakesFoundNicely") }
        public static var noLessonsForThisChoice: String { L10n.text("learn.noLessonsForThisChoice") }
        public static func ofDone(_ done: Any, _ count: Any) -> String { L10n.text("learn.ofDone", done, count) }
        public static var oneLevelUpToKeep: String { L10n.text("learn.oneLevelUpToKeep") }
        public static func openOn(_ source: Any) -> String { L10n.text("learn.openOn", source) }
        public static var openTheLesson: String { L10n.text("learn.openTheLesson") }
        public static func pitchedAt(_ title: Any) -> String { L10n.text("learn.pitchedAt", title) }
        public static var realBbcAndGuardianProgrammes: String { L10n.text("learn.realBbcAndGuardianProgrammes") }
        public static func revision(_ title: Any) -> String { L10n.text("learn.revision", title) }
        public static var roadToC2: String { L10n.text("learn.roadToC2") }
        public static var speakbettersOwnQuestions: String { L10n.text("learn.speakbettersOwnQuestions") }
        public static func stretch(_ title: Any) -> String { L10n.text("learn.stretch", title) }
        public static var surpriseMeWithAChallenge: String { L10n.text("learn.surpriseMeWithAChallenge") }
        public static var thisIphoneCantRunApple: String { L10n.text("learn.thisIphoneCantRunApple") }
        public static func thisLessonCouldntBeMarked(_ localizedDescription: Any) -> String { L10n.text("learn.thisLessonCouldntBeMarked", localizedDescription) }
        public static func tryToUse(_ focus: Any) -> String { L10n.text("learn.tryToUse", focus) }
        public static var turnOnAppleIntelligenceIn: String { L10n.text("learn.turnOnAppleIntelligenceIn") }
        public static func uses(_ focus: Any) -> String { L10n.text("learn.uses", focus) }
        public static func words(_ wordCount: Any) -> String { L10n.text("learn.words", wordCount) }
        public static var writtenForYouByApple: String { L10n.text("learn.writtenForYouByApple") }
        public static var yourAnswerCouldntBeChecked: String { L10n.text("learn.yourAnswerCouldntBeChecked") }
        public static func yourFeedbackIsBelowBut(_ localizedDescription: Any) -> String { L10n.text("learn.yourFeedbackIsBelowBut", localizedDescription) }
        public static func yourLessonProgressCouldntBe(_ localizedDescription: Any) -> String { L10n.text("learn.yourLessonProgressCouldntBe", localizedDescription) }
        public static func yourLevel(_ title: Any) -> String { L10n.text("learn.yourLevel", title) }
    }
    public enum LessonDetail {
        public static var answerAloud: String { L10n.text("lessonDetail.answerAloud") }
        public static func better(_ suggestion: Any) -> String { L10n.text("lessonDetail.better", suggestion) }
        public static var checkMyEnglish: String { L10n.text("lessonDetail.checkMyEnglish") }
        public static var differentQuestions: String { L10n.text("lessonDetail.differentQuestions") }
        public static var finished: String { L10n.text("lessonDetail.finished") }
        public static var hideTypedAnswer: String { L10n.text("lessonDetail.hideTypedAnswer") }
        public static var markDoneWithoutRating: String { L10n.text("lessonDetail.markDoneWithoutRating") }
        public static var nowUseIt: String { L10n.text("lessonDetail.nowUseIt") }
        public static var richerWordsToTry: String { L10n.text("lessonDetail.richerWordsToTry") }
        public static var sayIt: String { L10n.text("lessonDetail.sayIt") }
        public static var typeMyAnswerInstead: String { L10n.text("lessonDetail.typeMyAnswerInstead") }
        public static var writeIt: String { L10n.text("lessonDetail.writeIt") }
        public static var writingQuestionsForYou: String { L10n.text("lessonDetail.writingQuestionsForYou") }
        public static func youWrote(_ original: Any) -> String { L10n.text("lessonDetail.youWrote", original) }
        public static var yourAnswer: String { L10n.text("lessonDetail.yourAnswer") }
        public static var yourAnswerPolished: String { L10n.text("lessonDetail.yourAnswerPolished") }
    }
    public enum Levels {
        public static func aboutMonths(_ months: Any) -> String { L10n.text("levels.aboutMonths", months) }
        public static func aboutWeek(_ weeks: Any, _ s: Any) -> String { L10n.text("levels.aboutWeek", weeks, s) }
        public static func aboutYears(_ value: Any) -> String { L10n.text("levels.aboutYears", value) }
        public static var allSkills: String { L10n.text("levels.allSkills") }
        public static func atMinutesADayIs(_ dailyMinutes: Any, _ rawValue: Any, _ weeksFromNow: Any) -> String { L10n.text("levels.atMinutesADayIs", dailyMinutes, rawValue, weeksFromNow) }
        public static func changeTo(_ rawValue: Any) -> String { L10n.text("levels.changeTo", rawValue) }
        public static var checkDone: String { L10n.text("levels.checkDone") }
        public static var chooseYourCurrentLevelFor: String { L10n.text("levels.chooseYourCurrentLevelFor") }
        public static var done: String { L10n.text("levels.done") }
        public static var estimatesUseTheCommonGuide: String { L10n.text("levels.estimatesUseTheCommonGuide") }
        public static var everyFourWeeksTryA: String { L10n.text("levels.everyFourWeeksTryA") }
        public static func extraTimeTodayGoesTo(_ lowercased: Any) -> String { L10n.text("levels.extraTimeTodayGoesTo", lowercased) }
        public static var goal: String { L10n.text("levels.goal") }
        public static var howMuchToPractise: String { L10n.text("levels.howMuchToPractise") }
        public static var levelCheck: String { L10n.text("levels.levelCheck") }
        public static var levelsAndGoal: String { L10n.text("levels.levelsAndGoal") }
        public static var markThisMonthsCheckAs: String { L10n.text("levels.markThisMonthsCheckAs") }
        public static func minutesADay(_ dailyMinutes: Any) -> String { L10n.text("levels.minutesADay", dailyMinutes) }
        public static func ofRecentTasksAtEffective(_ goodResults: Any, _ needed: Any) -> String { L10n.text("levels.ofRecentTasksAtEffective", goodResults, needed) }
        public static var pickTheLevelThatFeels: String { L10n.text("levels.pickTheLevelThatFeels") }
        public static func progressTowardsTheNextLevel(_ title: Any) -> String { L10n.text("levels.progressTowardsTheNextLevel", title) }
        public static var roadmap: String { L10n.text("levels.roadmap") }
        public static var setYourLevels: String { L10n.text("levels.setYourLevels") }
        public static func suggestedForMinutesADay(_ rawValue: Any, _ suggestedDailyMinutes: Any, _ rawValue2: Any, _ weeksFromNow: Any, _ weeksFromNow2: Any) -> String { L10n.text("levels.suggestedForMinutesADay", rawValue, suggestedDailyMinutes, rawValue2, weeksFromNow, weeksFromNow2) }
        public static func thisLevelFeelsToughAt(_ rawValue: Any) -> String { L10n.text("levels.thisLevelFeelsToughAt", rawValue) }
        public static var timeForYourMonthlyLevel: String { L10n.text("levels.timeForYourMonthlyLevel") }
        public static var tryAChallengeOneLevel: String { L10n.text("levels.tryAChallengeOneLevel") }
        public static func useMinutes(_ suggestedDailyMinutes: Any) -> String { L10n.text("levels.useMinutes", suggestedDailyMinutes) }
        public static var whereAreYouNow: String { L10n.text("levels.whereAreYouNow") }
        public static var workingLevel: String { L10n.text("levels.workingLevel") }
        public static func yourChangeCouldntBeSaved(_ localizedDescription: Any) -> String { L10n.text("levels.yourChangeCouldntBeSaved", localizedDescription) }
        public static func yourLevelsCouldntBeLoaded(_ localizedDescription: Any) -> String { L10n.text("levels.yourLevelsCouldntBeLoaded", localizedDescription) }
        public static func yourMinutesADayIs(_ dailyMinutes: Any, _ rawValue: Any) -> String { L10n.text("levels.yourMinutesADayIs", dailyMinutes, rawValue) }
        public static func yourPathTo(_ rawValue: Any) -> String { L10n.text("levels.yourPathTo", rawValue) }
        public static func youreConsistentlyDoingWellReady(_ rawValue: Any) -> String { L10n.text("levels.youreConsistentlyDoingWellReady", rawValue) }
        public static func youveReachedYourGoal(_ rawValue: Any) -> String { L10n.text("levels.youveReachedYourGoal", rawValue) }
        public static func youveReachedYourGoalKeep(_ rawValue: Any) -> String { L10n.text("levels.youveReachedYourGoalKeep", rawValue) }
    }
    public enum MyEnglish {
        public static var examples: String { L10n.text("myEnglish.examples") }
        public static var examplesToGetYouStarted: String { L10n.text("myEnglish.examplesToGetYouStarted") }
        public static func insteadOf(_ original: Any) -> String { L10n.text("myEnglish.insteadOf", original) }
        public static var moreExamples: String { L10n.text("myEnglish.moreExamples") }
        public static var naturalBritishEnglish: String { L10n.text("myEnglish.naturalBritishEnglish") }
        public static var nothingSavedYetSaveCorrections: String { L10n.text("myEnglish.nothingSavedYetSaveCorrections") }
        public static var readsTheBetterWordingIn: String { L10n.text("myEnglish.readsTheBetterWordingIn") }
        public static var removeFromMyEnglish: String { L10n.text("myEnglish.removeFromMyEnglish") }
        public static func thisCouldntBeDeleted(_ localizedDescription: Any) -> String { L10n.text("myEnglish.thisCouldntBeDeleted", localizedDescription) }
        public static func tryText(_ alternative: Any) -> String { L10n.text("myEnglish.tryText", alternative) }
        public static var yourExpressions: String { L10n.text("myEnglish.yourExpressions") }
        public static func yourExpressionsCouldntBeLoaded(_ localizedDescription: Any) -> String { L10n.text("myEnglish.yourExpressionsCouldntBeLoaded", localizedDescription) }
        public static var yourOwnEnglishFromYour: String { L10n.text("myEnglish.yourOwnEnglishFromYour") }
        public static func yourSavedEnglishCouldntBe(_ localizedDescription: Any) -> String { L10n.text("myEnglish.yourSavedEnglishCouldntBe", localizedDescription) }
    }
    public enum Practice {
        public static var aFreshSituationEveryTime: String { L10n.text("practice.aFreshSituationEveryTime") }
        public static var aNewConversation: String { L10n.text("practice.aNewConversation") }
        public static var aScenarioCouldntBeMade: String { L10n.text("practice.aScenarioCouldntBeMade") }
        public static var anotherOne: String { L10n.text("practice.anotherOne") }
        public static var appleIntelligenceIsntAvailableSo: String { L10n.text("practice.appleIntelligenceIsntAvailableSo") }
        public static var createAScenario: String { L10n.text("practice.createAScenario") }
        public static var examplesToGetYouStarted: String { L10n.text("practice.examplesToGetYouStarted") }
        public static var kindOfSituation: String { L10n.text("practice.kindOfSituation") }
        public static var mixedFromSpeakbettersBuiltIn: String { L10n.text("practice.mixedFromSpeakbettersBuiltIn") }
        public static var naturalBritishEnglish: String { L10n.text("practice.naturalBritishEnglish") }
        public static func pitchedAt(_ title: Any) -> String { L10n.text("practice.pitchedAt", title) }
        public static var startSpeaking: String { L10n.text("practice.startSpeaking") }
        public static var surpriseMe: String { L10n.text("practice.surpriseMe") }
        public static var usesAppleIntelligenceOnYour: String { L10n.text("practice.usesAppleIntelligenceOnYour") }
        public static var writtenForYouByApple: String { L10n.text("practice.writtenForYouByApple") }
    }
    public enum PracticeSession {
        public static func aimForAboutSeconds(_ suggestedSeconds: Any) -> String { L10n.text("practiceSession.aimForAboutSeconds", suggestedSeconds) }
        public static var cancel: String { L10n.text("practiceSession.cancel") }
        public static var openSettings: String { L10n.text("practiceSession.openSettings") }
        public static var pressAndHoldToSpeak: String { L10n.text("practiceSession.pressAndHoldToSpeak") }
        public static var recordYourAnswer: String { L10n.text("practiceSession.recordYourAnswer") }
        public static func recordingTime(_ elapsedText: Any) -> String { L10n.text("practiceSession.recordingTime", elapsedText) }
        public static var speakbetterNeedsTheMicrophoneTo: String { L10n.text("practiceSession.speakbetterNeedsTheMicrophoneTo") }
        public static var stopRecording: String { L10n.text("practiceSession.stopRecording") }
        public static func thisAttemptCouldntBeSaved(_ localizedDescription: Any) -> String { L10n.text("practiceSession.thisAttemptCouldntBeSaved", localizedDescription) }
        public static func thisTime(_ focus: Any) -> String { L10n.text("practiceSession.thisTime", focus) }
        public static var tryAgain: String { L10n.text("practiceSession.tryAgain") }
        public static var working: String { L10n.text("practiceSession.working") }
    }
    public enum Progress {
        public static var noPracticeYet: String { L10n.text("progress.noPracticeYet") }
        public static var noTranscript: String { L10n.text("progress.noTranscript") }
        public static var practice: String { L10n.text("progress.practice") }
        public static var recentPractice: String { L10n.text("progress.recentPractice") }
        public static var recordingsAndTranscriptsStayOn: String { L10n.text("progress.recordingsAndTranscriptsStayOn") }
        public static func thatAttemptCouldntBeDeleted(_ localizedDescription: Any) -> String { L10n.text("progress.thatAttemptCouldntBeDeleted", localizedDescription) }
        public static func wpm(_ value: Any) -> String { L10n.text("progress.wpm", value) }
        public static var yourRecordingsAndMeasurementsWill: String { L10n.text("progress.yourRecordingsAndMeasurementsWill") }
        public static func yourSavedPracticeCouldntBe(_ localizedDescription: Any) -> String { L10n.text("progress.yourSavedPracticeCouldntBe", localizedDescription) }
    }
    public enum Reminders {
        public static func at(_ date: Any, _ date2: Any) -> String { L10n.text("reminders.at", date, date2) }
        public static var dailyReminder: String { L10n.text("reminders.dailyReminder") }
        public static var done: String { L10n.text("reminders.done") }
        public static var ifYouMissADay: String { L10n.text("reminders.ifYouMissADay") }
        public static func nextAFriendlyNudge(_ when: Any) -> String { L10n.text("reminders.nextAFriendlyNudge", when) }
        public static func nextReminder(_ when: Any) -> String { L10n.text("reminders.nextReminder", when) }
        public static var notificationsAreTurnedOffFor: String { L10n.text("reminders.notificationsAreTurnedOffFor") }
        public static var nudgeAfterAMissedDay: String { L10n.text("reminders.nudgeAfterAMissedDay") }
        public static func on(_ weekday: Any) -> String { L10n.text("reminders.on", weekday) }
        public static var oneReminderADayAt: String { L10n.text("reminders.oneReminderADayAt") }
        public static var openSettings: String { L10n.text("reminders.openSettings") }
        public static var reminders: String { L10n.text("reminders.reminders") }
        public static var time: String { L10n.text("reminders.time") }
        public static var today: String { L10n.text("reminders.today") }
        public static var tomorrow: String { L10n.text("reminders.tomorrow") }
        public static var whenYouTurnRemindersOn: String { L10n.text("reminders.whenYouTurnRemindersOn") }
        public static func yourReminderSettingsCouldntBe(_ localizedDescription: Any) -> String { L10n.text("reminders.yourReminderSettingsCouldntBe", localizedDescription) }
        public static func yourReminderSettingsCouldntBe2(_ localizedDescription: Any) -> String { L10n.text("reminders.yourReminderSettingsCouldntBe2", localizedDescription) }
        public static var yourRemindersCouldntBeScheduled: String { L10n.text("reminders.yourRemindersCouldntBeScheduled") }
        public static var youreAllSetTheresNothing: String { L10n.text("reminders.youreAllSetTheresNothing") }
    }
    public enum Report {
        public static var allowSpeechRecognition: String { L10n.text("report.allowSpeechRecognition") }
        public static var allowSpeechRecognitionToSee: String { L10n.text("report.allowSpeechRecognitionToSee") }
        public static var askingForMicrophoneAccess: String { L10n.text("report.askingForMicrophoneAccess") }
        public static var britishEnglishTranscriptionIsntSupported: String { L10n.text("report.britishEnglishTranscriptionIsntSupported") }
        public static var britishEnglishTranscriptionIsntSupported2: String { L10n.text("report.britishEnglishTranscriptionIsntSupported2") }
        public static var checkingYourAnswer: String { L10n.text("report.checkingYourAnswer") }
        public static var downloadBritishEnglish: String { L10n.text("report.downloadBritishEnglish") }
        public static var downloadTheBritishEnglishSpeech: String { L10n.text("report.downloadTheBritishEnglishSpeech") }
        public static var exactlyAsRecognisedWithNo: String { L10n.text("report.exactlyAsRecognisedWithNo") }
        public static var fillersHeard: String { L10n.text("report.fillersHeard") }
        public static var finishingTheRecording: String { L10n.text("report.finishingTheRecording") }
        public static var gettingReady: String { L10n.text("report.gettingReady") }
        public static var hearAMoreNaturalVersion: String { L10n.text("report.hearAMoreNaturalVersion") }
        public static var heresHowItWent: String { L10n.text("report.heresHowItWent") }
        public static var improveAndRepeat: String { L10n.text("report.improveAndRepeat") }
        public static var length: String { L10n.text("report.length") }
        public static var listeningLetGoWhenYouve: String { L10n.text("report.listeningLetGoWhenYouve") }
        public static var longPauses: String { L10n.text("report.longPauses") }
        public static var measurements: String { L10n.text("report.measurements") }
        public static var microphoneAccessIsTurnedOff: String { L10n.text("report.microphoneAccessIsTurnedOff") }
        public static var noSpeechWasRecognisedTry: String { L10n.text("report.noSpeechWasRecognisedTry") }
        public static var noTranscript: String { L10n.text("report.noTranscript") }
        public static var notMeasured: String { L10n.text("report.notMeasured") }
        public static var onDeviceTranscriptionIsntAvailable: String { L10n.text("report.onDeviceTranscriptionIsntAvailable") }
        public static var onlyAFewWordsRecognised: String { L10n.text("report.onlyAFewWordsRecognised") }
        public static var openSettings: String { L10n.text("report.openSettings") }
        public static var pace: String { L10n.text("report.pace") }
        public static var playRecording: String { L10n.text("report.playRecording") }
        public static var pressAndHoldTheMicrophone: String { L10n.text("report.pressAndHoldTheMicrophone") }
        public static func recordingStoppedUnexpectedlyPleaseTry(_ detail: Any) -> String { L10n.text("report.recordingStoppedUnexpectedlyPleaseTry", detail) }
        public static var recordingWasInterrupted: String { L10n.text("report.recordingWasInterrupted") }
        public static var someFillersMayNotBe: String { L10n.text("report.someFillersMayNotBe") }
        public static var speechRecognitionIsTurnedOff: String { L10n.text("report.speechRecognitionIsTurnedOff") }
        public static var speechRecognitionIsTurnedOff2: String { L10n.text("report.speechRecognitionIsTurnedOff2") }
        public static var tapAllowSpeechRecognitionAbove: String { L10n.text("report.tapAllowSpeechRecognitionAbove") }
        public static var thatWasVeryShortPress: String { L10n.text("report.thatWasVeryShortPress") }
        public static var theBritishEnglishSpeechModel: String { L10n.text("report.theBritishEnglishSpeechModel") }
        public static var theIphonesAudioRestartedSo: String { L10n.text("report.theIphonesAudioRestartedSo") }
        public static var theMicrophoneIsntAvailableRight: String { L10n.text("report.theMicrophoneIsntAvailableRight") }
        public static var tooShortToMeasurePace: String { L10n.text("report.tooShortToMeasurePace") }
        public static func transcriptionDidntWorkThisTime(_ detail: Any) -> String { L10n.text("report.transcriptionDidntWorkThisTime", detail) }
        public static var transcriptsArentAvailableOnThis: String { L10n.text("report.transcriptsArentAvailableOnThis") }
        public static var tryAgain: String { L10n.text("report.tryAgain") }
        public static var veryQuietInputCheckThe: String { L10n.text("report.veryQuietInputCheckThe") }
        public static var whatYouSaid: String { L10n.text("report.whatYouSaid") }
        public static var words: String { L10n.text("report.words") }
        public static func wordsAMinute(_ value: Any) -> String { L10n.text("report.wordsAMinute", value) }
        public static var writingDownWhatYouSaid: String { L10n.text("report.writingDownWhatYouSaid") }
    }
    public enum Shadowing {
        public static var aMoreNaturalWayTo: String { L10n.text("shadowing.aMoreNaturalWayTo") }
        public static var beforeAndAfter: String { L10n.text("shadowing.beforeAndAfter") }
        public static var better: String { L10n.text("shadowing.better") }
        public static var everyTryBuildsTheHabit: String { L10n.text("shadowing.everyTryBuildsTheHabit") }
        public static var findingABetterWording: String { L10n.text("shadowing.findingABetterWording") }
        public static var first: String { L10n.text("shadowing.first") }
        public static var firstTry: String { L10n.text("shadowing.firstTry") }
        public static var improveAndRepeat: String { L10n.text("shadowing.improveAndRepeat") }
        public static func insteadOf(_ original: Any) -> String { L10n.text("shadowing.insteadOf", original) }
        public static var listenFirstThenSayThe: String { L10n.text("shadowing.listenFirstThenSayThe") }
        public static var listenFor: String { L10n.text("shadowing.listenFor") }
        public static var noBritishEnglishVoiceIs: String { L10n.text("shadowing.noBritishEnglishVoiceIs") }
        public static var notMeasured: String { L10n.text("shadowing.notMeasured") }
        public static var notYet: String { L10n.text("shadowing.notYet") }
        public static var nothingNeededChangingShadowYour: String { L10n.text("shadowing.nothingNeededChangingShadowYour") }
        public static var oneThingImprovedOnYour: String { L10n.text("shadowing.oneThingImprovedOnYour") }
        public static var phrasesToKeep: String { L10n.text("shadowing.phrasesToKeep") }
        public static var playFirstTry: String { L10n.text("shadowing.playFirstTry") }
        public static var playRetry: String { L10n.text("shadowing.playRetry") }
        public static var readsTheBetterVersionIn: String { L10n.text("shadowing.readsTheBetterVersionIn") }
        public static var readsTheBetterVersionSlowly: String { L10n.text("shadowing.readsTheBetterVersionSlowly") }
        public static var recordAgain: String { L10n.text("shadowing.recordAgain") }
        public static func recordingTime(_ elapsedText: Any) -> String { L10n.text("shadowing.recordingTime", elapsedText) }
        public static var retry: String { L10n.text("shadowing.retry") }
        public static var same: String { L10n.text("shadowing.same") }
        public static var saveAll: String { L10n.text("shadowing.saveAll") }
        public static var saveThemToMyEnglish: String { L10n.text("shadowing.saveThemToMyEnglish") }
        public static var saveToMyEnglish: String { L10n.text("shadowing.saveToMyEnglish") }
        public static var savedToMyEnglish: String { L10n.text("shadowing.savedToMyEnglish") }
        public static var suggestedByAppleIntelligenceOn: String { L10n.text("shadowing.suggestedByAppleIntelligenceOn") }
        public static var suggestedBySpeakbettersBuiltIn: String { L10n.text("shadowing.suggestedBySpeakbettersBuiltIn") }
        public static func thingsImprovedOnYourRetry(_ better: Any) -> String { L10n.text("shadowing.thingsImprovedOnYourRetry", better) }
        public static func thisCouldntBeSavedTo(_ localizedDescription: Any) -> String { L10n.text("shadowing.thisCouldntBeSavedTo", localizedDescription) }
        public static var tryAgain: String { L10n.text("shadowing.tryAgain") }
        public static func tryText(_ suggestion: Any) -> String { L10n.text("shadowing.tryText", suggestion) }
        public static var working: String { L10n.text("shadowing.working") }
        public static var yesIWentToSeaside: String { L10n.text("shadowing.yesIWentToSeaside") }
        public static var youSaid: String { L10n.text("shadowing.youSaid") }
        public static var yourTurn: String { L10n.text("shadowing.yourTurn") }
    }
    public enum Tabs {
        public static var learn: String { L10n.text("tabs.learn") }
        public static var myEnglish: String { L10n.text("tabs.myEnglish") }
        public static var practice: String { L10n.text("tabs.practice") }
        public static var progress: String { L10n.text("tabs.progress") }
        public static var today: String { L10n.text("tabs.today") }
    }
    public enum Today {
        public static func min(_ minutes: Any) -> String { L10n.text("today.min", minutes) }
        public static func minutes(_ plan: Any) -> String { L10n.text("today.minutes", plan) }
        public static var nextUp: String { L10n.text("today.nextUp") }
        public static var nothingPractisedYetToday: String { L10n.text("today.nothingPractisedYetToday") }
        public static func practisedToday(_ today: Any) -> String { L10n.text("today.practisedToday", today) }
        public static var startSpeaking: String { L10n.text("today.startSpeaking") }
        public static var storageUnavailable: String { L10n.text("today.storageUnavailable") }
        public static var todaysPlan: String { L10n.text("today.todaysPlan") }
        public static func yourDailyTimeCouldntBe(_ localizedDescription: Any) -> String { L10n.text("today.yourDailyTimeCouldntBe", localizedDescription) }
        public static func yourSavedPracticeCouldntBe(_ localizedDescription: Any) -> String { L10n.text("today.yourSavedPracticeCouldntBe", localizedDescription) }
    }
    public enum WritingHome {
        public static var aNewTaskCouldntBe: String { L10n.text("writingHome.aNewTaskCouldntBe") }
        public static func aStepTowardsYourGoal(_ title: Any) -> String { L10n.text("writingHome.aStepTowardsYourGoal", title) }
        public static var appleIntelligenceChecksYourGrammar: String { L10n.text("writingHome.appleIntelligenceChecksYourGrammar") }
        public static var appleIntelligenceIsStillGetting: String { L10n.text("writingHome.appleIntelligenceIsStillGetting") }
        public static var atYourLevel: String { L10n.text("writingHome.atYourLevel") }
        public static var checkedByAppleIntelligenceOn: String { L10n.text("writingHome.checkedByAppleIntelligenceOn") }
        public static var checkedWithTheAppsBuilt: String { L10n.text("writingHome.checkedWithTheAppsBuilt") }
        public static var emailsMessagesOpinionsAndWorkplace: String { L10n.text("writingHome.emailsMessagesOpinionsAndWorkplace") }
        public static var formal: String { L10n.text("writingHome.formal") }
        public static var friendly: String { L10n.text("writingHome.friendly") }
        public static var grammarAndPhrasingFeedbackNeeds: String { L10n.text("writingHome.grammarAndPhrasingFeedbackNeeds") }
        public static var makingATask: String { L10n.text("writingHome.makingATask") }
        public static var newTaskFromAppleIntelligence: String { L10n.text("writingHome.newTaskFromAppleIntelligence") }
        public static func rewrite(_ title: Any) -> String { L10n.text("writingHome.rewrite", title) }
        public static var stretchYourself: String { L10n.text("writingHome.stretchYourself") }
        public static var turnOnAppleIntelligenceIn: String { L10n.text("writingHome.turnOnAppleIntelligenceIn") }
        public static func words(_ wordCount: Any) -> String { L10n.text("writingHome.words", wordCount) }
        public static var workplace: String { L10n.text("writingHome.workplace") }
        public static var writing: String { L10n.text("writingHome.writing") }
        public static var writingPractice: String { L10n.text("writingHome.writingPractice") }
        public static var yourRecentWriting: String { L10n.text("writingHome.yourRecentWriting") }
        public static func yourWritingCouldntBeLoaded(_ localizedDescription: Any) -> String { L10n.text("writingHome.yourWritingCouldntBeLoaded", localizedDescription) }
        public static func yourWritingLevelGoal(_ title: Any, _ rawValue: Any) -> String { L10n.text("writingHome.yourWritingLevelGoal", title, rawValue) }
    }
    public enum WritingPractice {
        public static func aLittleLongAimFor(_ count: Any, _ lengthText: Any) -> String { L10n.text("writingPractice.aLittleLongAimFor", count, lengthText) }
        public static func aimFor(_ count: Any, _ lengthText: Any) -> String { L10n.text("writingPractice.aimFor", count, lengthText) }
        public static var appleIntelligenceIsReadingYour: String { L10n.text("writingPractice.appleIntelligenceIsReadingYour") }
        public static var backToFeedback: String { L10n.text("writingPractice.backToFeedback") }
        public static var cancel: String { L10n.text("writingPractice.cancel") }
        public static var checkMyRewrite: String { L10n.text("writingPractice.checkMyRewrite") }
        public static var checkMyWriting: String { L10n.text("writingPractice.checkMyWriting") }
        public static var checkingYourWriting: String { L10n.text("writingPractice.checkingYourWriting") }
        public static var comparedWithYourFirstVersion: String { L10n.text("writingPractice.comparedWithYourFirstVersion") }
        public static var corrections: String { L10n.text("writingPractice.corrections") }
        public static var correctionsNeedAppleIntelligenceSo: String { L10n.text("writingPractice.correctionsNeedAppleIntelligenceSo") }
        public static var fixed: String { L10n.text("writingPractice.fixed") }
        public static func goodLength(_ count: Any) -> String { L10n.text("writingPractice.goodLength", count) }
        public static func insteadOf(_ original: Any, _ suggestion: Any) -> String { L10n.text("writingPractice.insteadOf", original, suggestion) }
        public static var n1Word: String { L10n.text("writingPractice.n1Word") }
        public static var noCorrectionsThisTimeWell: String { L10n.text("writingPractice.noCorrectionsThisTimeWell") }
        public static var notChecked: String { L10n.text("writingPractice.notChecked") }
        public static var nowRewriteIt: String { L10n.text("writingPractice.nowRewriteIt") }
        public static var numberedWordsHaveACorrection: String { L10n.text("writingPractice.numberedWordsHaveACorrection") }
        public static var oneParagraphAtTheNext: String { L10n.text("writingPractice.oneParagraphAtTheNext") }
        public static func overall(_ title: Any) -> String { L10n.text("writingPractice.overall", title) }
        public static var rewrittenAnotherWay: String { L10n.text("writingPractice.rewrittenAnotherWay") }
        public static var richerVocabulary: String { L10n.text("writingPractice.richerVocabulary") }
        public static var saveAll: String { L10n.text("writingPractice.saveAll") }
        public static var saveToMyEnglish: String { L10n.text("writingPractice.saveToMyEnglish") }
        public static var savedToMyEnglish: String { L10n.text("writingPractice.savedToMyEnglish") }
        public static var showHints: String { L10n.text("writingPractice.showHints") }
        public static var startMyRewrite: String { L10n.text("writingPractice.startMyRewrite") }
        public static var stillThere: String { L10n.text("writingPractice.stillThere") }
        public static var thereWereNoCorrectionsTo: String { L10n.text("writingPractice.thereWereNoCorrectionsTo") }
        public static func thisCouldntBeSavedTo(_ localizedDescription: Any) -> String { L10n.text("writingPractice.thisCouldntBeSavedTo", localizedDescription) }
        public static func tryText(_ suggestion: Any) -> String { L10n.text("writingPractice.tryText", suggestion) }
        public static func tryToUse(_ focus: Any) -> String { L10n.text("writingPractice.tryToUse", focus) }
        public static func words(_ wordCount: Any) -> String { L10n.text("writingPractice.words", wordCount) }
        public static func wordsBeforeNow(_ wordCountBefore: Any, _ wordCountAfter: Any) -> String { L10n.text("writingPractice.wordsBeforeNow", wordCountBefore, wordCountAfter) }
        public static func wordsTask(_ wordCount: Any, _ lengthText: Any) -> String { L10n.text("writingPractice.wordsTask", wordCount, lengthText) }
        public static var wordsToStretchTowardsC1: String { L10n.text("writingPractice.wordsToStretchTowardsC1") }
        public static func youDealtWithOfCorrections(_ resolvedCount: Any, _ count: Any) -> String { L10n.text("writingPractice.youDealtWithOfCorrections", resolvedCount, count) }
        public static func youWrote(_ original: Any) -> String { L10n.text("writingPractice.youWrote", original) }
        public static func yourFeedbackIsBelowBut(_ localizedDescription: Any) -> String { L10n.text("writingPractice.yourFeedbackIsBelowBut", localizedDescription) }
        public static var yourRewrite: String { L10n.text("writingPractice.yourRewrite") }
        public static var yourWriting: String { L10n.text("writingPractice.yourWriting") }
        public static func yourWritingCouldntBeChecked(_ localizedDescription: Any) -> String { L10n.text("writingPractice.yourWritingCouldntBeChecked", localizedDescription) }
    }
}
