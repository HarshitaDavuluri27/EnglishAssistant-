#if canImport(SwiftUI)
import SwiftUI
import Domain
import DesignSystem

/// Opens the challenge screen, for one kind or a surprise.
struct ChallengeRoute: Hashable {
    var kind: ChallengeKind?
}

/// Learn tab: LearnEnglish lessons by level and skill, then the road to C2.
/// Lessons open at the original source in an in-app browser.
struct LearnView: View {
    @State private var viewModel: LearnViewModel
    private let columns = [GridItem(.adaptive(minimum: 280), spacing: Spacing.m, alignment: .top)]

    init(viewModel: LearnViewModel) {
        _viewModel = State(initialValue: viewModel)
    }

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: Spacing.l) {
                if let notice = viewModel.modelNotice {
                    Label(notice, systemImage: "sparkles")
                        .font(.footnote)
                        .foregroundStyle(Color.sbSecondaryText)
                        .sbCard()
                }
                if let error = viewModel.errorMessage {
                    Label(error, systemImage: "exclamationmark.triangle")
                        .font(.footnote)
                        .foregroundStyle(Color.sbPrimary)
                        .sbCard()
                }

                filters

                ForEach(viewModel.sections) { section in
                    VStack(alignment: .leading, spacing: Spacing.s) {
                        SectionHeader(section.title, subtitle: section.subtitle)
                        LazyVGrid(columns: columns, alignment: .leading, spacing: Spacing.s) {
                            ForEach(section.rows) { row in
                                NavigationLink(value: row.lesson) { LessonCard(row: row) }
                                    .buttonStyle(.plain)
                            }
                        }
                    }
                }

                roadToC2

                Text(viewModel.attribution)
                    .font(.footnote)
                    .foregroundStyle(Color.sbSecondaryText)
            }
            .padding(Spacing.m)
            .sbScreenWidth()
        }
        .sbScreenBackground()
        .navigationTitle(AppTab.learn.title)
        .task { await viewModel.load() }
        .learnDestinations()
    }

    private var filters: some View {
        VStack(alignment: .leading, spacing: Spacing.xs) {
            ScrollView(.horizontal, showsIndicators: false) {
                HStack(spacing: Spacing.xs) {
                    SkillChip(title: "All", symbol: "square.grid.2x2", isSelected: viewModel.selectedSkill == nil) {
                        viewModel.selectedSkill = nil
                    }
                    ForEach(viewModel.skills) { skill in
                        SkillChip(title: skill.title, symbol: skill.symbolName, isSelected: viewModel.selectedSkill == skill) {
                            viewModel.selectedSkill = skill
                        }
                    }
                }
            }
            HStack {
                Menu {
                    Button("My level (\(viewModel.automaticLevel.rawValue))") { viewModel.levelOverride = nil }
                    ForEach(viewModel.levels, id: \.self) { level in
                        Button(level.title) { viewModel.levelOverride = level }
                    }
                } label: {
                    Label(viewModel.levelMenuTitle, systemImage: "chart.bar")
                        .frame(minHeight: Layout.minimumTapTarget)
                }
                Spacer()
                Text(viewModel.progressText)
                    .font(.subheadline)
                    .foregroundStyle(Color.sbSecondaryText)
            }
        }
    }

    private var roadToC2: some View {
        VStack(alignment: .leading, spacing: Spacing.s) {
            SectionHeader("Road to C2", subtitle: "LearnEnglish stops at C1. These challenges train what comes after: nuance, idioms, tone and argument.")
            LazyVGrid(columns: columns, alignment: .leading, spacing: Spacing.s) {
                ForEach(viewModel.challengeKinds) { kind in
                    NavigationLink(value: ChallengeRoute(kind: kind)) {
                        VStack(alignment: .leading, spacing: Spacing.xxs) {
                            Label(kind.title, systemImage: kind.symbolName).font(.headline).foregroundStyle(Color.sbPrimary)
                            Text(kind.summary).font(.subheadline).foregroundStyle(Color.sbSecondaryText)
                                .multilineTextAlignment(.leading)
                        }
                        .frame(maxWidth: .infinity, minHeight: Layout.minimumTapTarget, alignment: .leading)
                        .sbCard()
                        .contentShape(Rectangle())
                    }
                    .buttonStyle(.plain)
                }
            }
            NavigationLink(value: ChallengeRoute(kind: nil)) {
                Label("Surprise me with a challenge", systemImage: "dice")
            }
            .buttonStyle(.sbPrimary)

            if !viewModel.roadToC2Rows.isEmpty {
                SectionHeader("Authentic British material", subtitle: "Real BBC and Guardian programmes and articles. Hard at first, and that's the point.")
                    .padding(.top, Spacing.s)
                LazyVGrid(columns: columns, alignment: .leading, spacing: Spacing.s) {
                    ForEach(viewModel.roadToC2Rows) { row in
                        NavigationLink(value: row.lesson) { LessonCard(row: row) }
                            .buttonStyle(.plain)
                    }
                }
            }
        }
    }
}

private struct SkillChip: View {
    let title: String
    let symbol: String
    let isSelected: Bool
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            Label(title, systemImage: symbol)
                .font(.subheadline.weight(isSelected ? .semibold : .regular))
                .padding(.horizontal, Spacing.s)
                .frame(minHeight: Layout.minimumTapTarget)
                .foregroundStyle(isSelected ? Color.sbOnAccent : Color.sbPrimary)
                .background(isSelected ? Color.sbAccent : Color.sbSurface, in: Capsule())
                .overlay(Capsule().strokeBorder(Color.sbSeparator, lineWidth: 1))
        }
        .buttonStyle(.plain)
        .accessibilityAddTraits(isSelected ? .isSelected : [])
    }
}

struct LessonCard: View {
    let row: LearnViewModel.LessonRow

    var body: some View {
        VStack(alignment: .leading, spacing: Spacing.xs) {
            HStack(alignment: .top) {
                Label(row.lesson.title, systemImage: row.lesson.skill.symbolName)
                    .font(.headline)
                    .foregroundStyle(Color.sbPrimary)
                    .multilineTextAlignment(.leading)
                Spacer()
                Image(systemName: "chevron.right").foregroundStyle(Color.sbSecondaryText).accessibilityHidden(true)
            }
            Text(row.detailText).font(.subheadline).foregroundStyle(Color.sbSecondaryText)
            if let done = row.doneText {
                StatusBadge(done, symbol: "checkmark.circle", tone: .growth)
            }
        }
        .frame(minHeight: Layout.minimumTapTarget)
        .sbCard()
        .contentShape(Rectangle())
        .accessibilityElement(children: .combine)
    }
}

extension View {
    /// Lesson, challenge and practice screens reachable from Learn.
    func learnDestinations() -> some View {
        modifier(LearnDestinations())
    }
}

private struct LearnDestinations: ViewModifier {
    @Environment(\.viewModelFactory) private var factory

    func body(content: Content) -> some View {
        content
            .navigationDestination(for: ExternalLesson.self) { lesson in
                if let factory { LessonDetailView(viewModel: factory.makeLessonDetail(lesson)) }
            }
            .navigationDestination(for: ChallengeRoute.self) { route in
                if let factory { ChallengeView(viewModel: factory.makeChallenge(kind: route.kind)) }
            }
            .scenarioDestination()
    }
}

#Preview {
    let factory = ViewModelFactory(dependencies: .preview())
    NavigationStack { LearnView(viewModel: factory.makeLearn()) }
        .environment(\.viewModelFactory, factory)
}
#endif
