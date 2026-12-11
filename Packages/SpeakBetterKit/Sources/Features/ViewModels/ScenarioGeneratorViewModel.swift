import Foundation
import Observation
import Domain

/// Makes a fresh small-talk scenario: a setting, a person and a topic mixed at the
/// learner's speaking level. Uses Apple's on-device model when it can, and the
/// built-in mixer otherwise.
@MainActor
@Observable
public final class ScenarioGeneratorViewModel {
    public enum State: Equatable, Sendable {
        case idle
        case generating
        case ready(Scenario)
        case failed(String)
    }

    public struct CategoryChoice: Identifiable, Equatable, Sendable {
        public var title: String
        public var category: ScenarioCategory?
        public var id: String { category?.id ?? "any" }
    }

    public private(set) var state: State = .idle
    public private(set) var levelText = ""
    public private(set) var engineNote = ""
    public var selectedCategory: ScenarioCategory?

    public let title = "A new conversation"
    public let subtitle = "A fresh situation every time: a place, a person and a topic, at your level."
    public let choices: [CategoryChoice] = [
        CategoryChoice(title: "Surprise me", category: nil),
        CategoryChoice(title: ScenarioCategory.britishLife.title, category: .britishLife),
        CategoryChoice(title: ScenarioCategory.smallTalk.title, category: .smallTalk),
        CategoryChoice(title: ScenarioCategory.socialLife.title, category: .socialLife),
        CategoryChoice(title: ScenarioCategory.workplace.title, category: .workplace),
        CategoryChoice(title: ScenarioCategory.networking.title, category: .networking),
    ]

    private let profiles: any ProfileRepository
    private let generators: Preferred<any ScenarioGenerator>
    private let status: any LanguageModelStatusService
    private let randomSeed: @Sendable () -> UInt64
    private var level: CEFRLevel = .b1

    public init(profiles: any ProfileRepository, generators: Preferred<any ScenarioGenerator>,
                status: any LanguageModelStatusService, randomSeed: @escaping @Sendable () -> UInt64) {
        self.profiles = profiles
        self.generators = generators
        self.status = status
        self.randomSeed = randomSeed
        levelText = "Pitched at \(level.title)"
    }

    public var scenario: Scenario? {
        if case .ready(let scenario) = state { return scenario }
        return nil
    }

    public var isGenerating: Bool { state == .generating }
    public var buttonTitle: String { scenario == nil ? "Create a scenario" : "Another one" }

    public var errorMessage: String? {
        if case .failed(let message) = state { return message }
        return nil
    }

    /// Where the scenario came from, in plain words.
    public var sourceText: String? {
        guard case .generated(let source) = scenario?.origin else { return nil }
        return source == .onDeviceModel ? "Written for you by Apple Intelligence on your iPhone" : "Mixed from SpeakBetter's built-in situations"
    }

    public func load() async {
        if let profile = try? await profiles.loadProfile() {
            level = profile.level(for: .speaking)
        }
        levelText = "Pitched at \(level.title)"
        engineNote = await status.availability().isAvailable
            ? "Uses Apple Intelligence on your iPhone."
            : "Apple Intelligence isn't available, so SpeakBetter mixes its own situations. They still change every time."
    }

    public func generate() async {
        state = .generating
        let recipe = ScenarioRecipe(request: ScenarioRequest(level: level, category: selectedCategory, seed: randomSeed()))
        do {
            let scenario = try await generators.run { try await $0.scenario(for: recipe) }
            state = .ready(scenario)
        } catch {
            state = .failed("A scenario couldn't be made just now. Please try again.")
        }
    }
}
