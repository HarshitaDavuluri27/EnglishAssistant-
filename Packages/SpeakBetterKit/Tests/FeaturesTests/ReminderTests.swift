import Foundation
import Testing
@testable import Domain
@testable import Features

/// A fixed clock and calendar: Thursday 10 December 2026, 10:00 in London (GMT).
private enum Clock {
    static let calendar: Calendar = {
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = TimeZone(identifier: "Europe/London") ?? .gmt
        calendar.locale = Locale(identifier: "en_GB")
        return calendar
    }()

    static func date(_ day: Int, _ hour: Int, _ minute: Int = 0) -> Date {
        calendar.date(from: DateComponents(year: 2026, month: 12, day: day, hour: hour, minute: minute)) ?? .distantPast
    }

    static let now = date(10, 10)
}

private func session(at date: Date) -> PracticeSession {
    PracticeSession(
        scenarioID: "smalltalk.weekend", startedAt: date,
        audio: RecordedAudio(fileName: "\(UUID()).m4a", duration: 60),
        transcript: nil, transcriptionIssue: nil,
        metrics: SpeechMetrics(duration: 60, wordsPerMinute: nil)
    )
}

@MainActor
private struct Harness {
    let repository: InMemoryLearningRepository
    let notifications: any ReminderScheduler
    /// The fake behind `notifications`, or an unused one when the test passed another scheduler.
    let fake: FakeReminderNotifications
    let factory: ViewModelFactory
    let viewModel: ReminderSettingsViewModel

    init(profile: LearningProfile = .default, sessions: [PracticeSession] = [],
         notifications: any ReminderScheduler = FakeReminderNotifications()) {
        repository = InMemoryLearningRepository(profile: profile, sessions: sessions)
        self.notifications = notifications
        self.fake = notifications as? FakeReminderNotifications ?? FakeReminderNotifications()
        let recorder = FakeAudioRecorder()
        let speech = FakeSpeechRecognizer(result: .success("Hi"))
        factory = ViewModelFactory(dependencies: AppDependencies(
            audio: AudioServices(microphonePermission: recorder, recorder: recorder, events: recorder, playback: FakePlayback()),
            speech: SpeechServices(setup: speech, transcription: speech),
            storage: LearnerStorage(profiles: repository, sessions: repository),
            reminders: notifications,
            context: AppContext(now: { Clock.now }, calendar: Clock.calendar, randomSeed: { 1 })
        ))
        viewModel = factory.makeReminderSettings()
    }

    func scheduled() async -> [PlannedReminder] { await fake.scheduled }
    func savedSettings() async throws -> ReminderSettings { try await repository.loadProfile().reminders }
}

private func profile(enabled: Bool, hour: Int = 19, minute: Int = 0, nudge: Bool = true, dailyMinutes: Int = 16) -> LearningProfile {
    var profile = LearningProfile.default
    profile.reminders = ReminderSettings(isEnabled: enabled, hour: hour, minute: minute, nudgeAfterMissedDay: nudge)
    profile.dailyMinutes = dailyMinutes
    return profile
}

@MainActor
@Suite("Reminders: settings, permission and rescheduling")
struct ReminderSettingsViewModelTests {
    @Test func startsOffAndExplainsThePermissionBeforeAsking() async {
        let h = Harness()
        await h.viewModel.load()
        #expect(!h.viewModel.isEnabled)
        #expect(!h.viewModel.showsOptions)
        #expect(h.viewModel.permission == .notAsked)
        #expect(h.viewModel.permissionMessage?.contains("your iPhone will ask") == true)
        #expect(await h.fake.requestCount == 0)
    }

    @Test func turningOnAsksPermissionThenSchedulesTheWeek() async throws {
        let h = Harness()
        await h.viewModel.load()
        await h.viewModel.setEnabled(true)
        #expect(h.viewModel.permission == .allowed)
        #expect(h.viewModel.isEnabled)
        #expect(try await h.savedSettings().isEnabled)
        let scheduled = await h.scheduled()
        #expect(scheduled.count == 7)
        #expect(scheduled.first?.date == Clock.date(10, 19))
        #expect(scheduled.allSatisfy { $0.kind == .daily })
        #expect(h.viewModel.nextReminderText == "Next reminder: today at 19:00.")
        #expect(h.viewModel.permissionMessage == nil)
    }

    @Test func refusingPermissionKeepsRemindersOff() async throws {
        let h = Harness(notifications: FakeReminderNotifications(grantOnRequest: false))
        await h.viewModel.load()
        await h.viewModel.setEnabled(true)
        #expect(!h.viewModel.isEnabled)
        #expect(h.viewModel.permission == .denied)
        #expect(h.viewModel.showsOpenSettings)
        #expect(h.viewModel.permissionMessage?.contains("Settings") == true)
        #expect(try await h.savedSettings().isEnabled == false)
        #expect(await h.scheduled().isEmpty)
    }

    @Test func turnedOffInSettingsLaterIsExplained() async {
        let h = Harness(profile: profile(enabled: true), notifications: FakeReminderNotifications(permission: .allowed))
        await h.fake.setPermission(.denied)
        await h.viewModel.load()
        #expect(h.viewModel.isEnabled)
        #expect(h.viewModel.showsOpenSettings)
        #expect(h.viewModel.nextReminderText == nil)
    }

    @Test func allowingInSettingsIsPickedUpWhenTheAppComesBack() async {
        let fake = FakeReminderNotifications(permission: .denied)
        let h = Harness(profile: profile(enabled: true), notifications: fake)
        await h.viewModel.load()
        #expect(h.viewModel.showsOpenSettings)
        await fake.setPermission(.allowed)
        await h.viewModel.appBecameActive()
        #expect(!h.viewModel.showsOpenSettings)
        #expect(h.viewModel.nextReminderText == "Next reminder: today at 19:00.")
    }

    @Test func aSchedulerThatCantReportPermissionTakesTheAnswer() async {
        let h = Harness(notifications: NoReminderScheduler(allowPermission: false))
        await h.viewModel.load()
        await h.viewModel.setEnabled(true)
        #expect(h.viewModel.permission == .denied)
        #expect(!h.viewModel.isEnabled)
    }

    @Test func choosingATimeReschedules() async throws {
        let h = Harness(profile: profile(enabled: true), notifications: FakeReminderNotifications(permission: .allowed))
        await h.viewModel.load()
        await h.viewModel.setTime(hour: 8, minute: 30)
        #expect(try await h.savedSettings().hour == 8)
        #expect(try await h.savedSettings().minute == 30)
        // 08:30 has already passed today, so the first one is tomorrow.
        #expect(await h.scheduled().first?.date == Clock.date(11, 8, 30))
        #expect(h.viewModel.nextReminderText?.hasPrefix("Next reminder: tomorrow at ") == true)
        #expect(h.viewModel.nextReminderText?.hasSuffix("8:30.") == true)
        #expect(h.viewModel.reminderTimeText.hasSuffix("8:30"))
    }

    @Test func timePickerDateSetsHourAndMinute() async throws {
        let h = Harness(profile: profile(enabled: true), notifications: FakeReminderNotifications(permission: .allowed))
        await h.viewModel.load()
        await h.viewModel.setTime(Clock.date(3, 21, 15))
        #expect(h.viewModel.hour == 21)
        #expect(h.viewModel.minute == 15)
    }

    @Test func turningOffClearsEveryReminder() async throws {
        let h = Harness(profile: profile(enabled: true), notifications: FakeReminderNotifications(permission: .allowed))
        await h.viewModel.appBecameActive()
        #expect(await h.scheduled().isEmpty == false)
        await h.viewModel.setEnabled(false)
        #expect(await h.scheduled().isEmpty)
        #expect(try await h.savedSettings().isEnabled == false)
        #expect(h.viewModel.nextReminderText == nil)
    }

    @Test func savingKeepsTheRestOfTheProfile() async throws {
        let h = Harness(profile: profile(enabled: true, dailyMinutes: 10), notifications: FakeReminderNotifications(permission: .allowed))
        await h.viewModel.load()
        // Another screen changes the profile while reminders are open.
        var changed = try await h.repository.loadProfile()
        changed.targetLevel = .c1
        try await h.repository.saveProfile(changed)
        await h.viewModel.setNudgeAfterMissedDay(false)
        let saved = try await h.repository.loadProfile()
        #expect(saved.dailyMinutes == 10)
        #expect(saved.targetLevel == .c1)
        #expect(!saved.reminders.nudgeAfterMissedDay)
    }

    @Test func practisingTodayCancelsTodaysReminder() async throws {
        let h = Harness(profile: profile(enabled: true), notifications: FakeReminderNotifications(permission: .allowed))
        await h.viewModel.appBecameActive()
        #expect(await h.scheduled().first?.date == Clock.date(10, 19))
        // Any screen that saves a session goes through the factory's repository.
        try await h.factory.dependencies.storage.sessions.save(session(at: Clock.date(10, 9)))
        #expect(await h.scheduled().first?.date == Clock.date(11, 19))
        #expect(await h.scheduled().count == 6)
    }

    @Test func missingADayBringsOneFriendlyNudge() async throws {
        // Last practised Tuesday; Wednesday was missed; Thursday gets the nudge.
        let h = Harness(profile: profile(enabled: true), sessions: [session(at: Clock.date(8, 18))],
                        notifications: FakeReminderNotifications(permission: .allowed))
        await h.viewModel.appBecameActive()
        let scheduled = await h.scheduled()
        #expect(scheduled.first?.kind == .missedDay)
        #expect(scheduled.first?.date == Clock.date(10, 19))
        #expect(scheduled.filter { $0.kind == .missedDay }.count == 1)
        #expect(Set(scheduled.map { $0.date }).count == scheduled.count, "never two reminders at once")
        #expect(h.viewModel.nextReminderText == "Next: a friendly nudge today at 19:00.")
    }

    @Test func theNudgeMovesOnAfterPractice() async throws {
        let h = Harness(profile: profile(enabled: true), sessions: [session(at: Clock.date(8, 18))],
                        notifications: FakeReminderNotifications(permission: .allowed))
        await h.viewModel.appBecameActive()
        try await h.factory.dependencies.storage.sessions.save(session(at: Clock.date(10, 9, 30)))
        let scheduled = await h.scheduled()
        // Practised Thursday, so a missed Friday would bring the nudge on Saturday.
        #expect(scheduled.first(where: { $0.kind == .missedDay })?.date == Clock.date(12, 19))
    }

    @Test func nudgeCanBeTurnedOff() async throws {
        let h = Harness(profile: profile(enabled: true, nudge: false), sessions: [session(at: Clock.date(8, 18))],
                        notifications: FakeReminderNotifications(permission: .allowed))
        await h.viewModel.appBecameActive()
        #expect(await h.scheduled().allSatisfy { $0.kind == .daily })
    }

    @Test func nudgeWordingIsEncouraging() async throws {
        let h = Harness(profile: profile(enabled: true), sessions: [session(at: Clock.date(8, 18))],
                        notifications: FakeReminderNotifications(permission: .allowed))
        await h.viewModel.appBecameActive()
        let texts = await h.scheduled().flatMap { [$0.title, $0.body] }.joined(separator: " ").lowercased()
        for nagging in ["don't forget", "you failed", "lost your streak", "hurry", "!"] {
            #expect(!texts.contains(nagging))
        }
    }

    @Test func aSchedulingFailureIsExplainedAndSettingsStillSave() async throws {
        let h = Harness(notifications: FakeReminderNotifications(permission: .allowed, failScheduling: true))
        await h.viewModel.load()
        await h.viewModel.setEnabled(true)
        #expect(try await h.savedSettings().isEnabled)
        #expect(h.viewModel.errorMessage?.contains("tried again") == true)
    }

    @Test func deletingASessionReplansToo() async throws {
        let today = session(at: Clock.date(10, 9))
        let h = Harness(profile: profile(enabled: true), sessions: [today],
                        notifications: FakeReminderNotifications(permission: .allowed))
        await h.viewModel.appBecameActive()
        #expect(await h.scheduled().first?.date == Clock.date(11, 19))
        try await h.factory.dependencies.storage.sessions.deleteSession(id: today.id)
        #expect(await h.scheduled().first?.date == Clock.date(10, 19))
    }
}
