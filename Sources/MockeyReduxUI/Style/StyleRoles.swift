#if os(iOS)
import MockeyReduxLib
import SwiftUI

// The views and the modifiers of this file give a component its role. Each reads the style from the
// environment and names a role of it. None states a color, a font, a spacing value, or the name of a symbol:
// `Style.swift` is the one place for those.

extension View {
    /// Gives a text the font and the color of its role.
    func textRole(_ role: KeyPath<Style.TextStyles, Style.TextStyle>) -> some View {
        modifier(TextRoleModifier(role: role))
    }
}

private struct TextRoleModifier: ViewModifier {
    @Environment(\.style) private var style
    let role: KeyPath<Style.TextStyles, Style.TextStyle>

    func body(content: Content) -> some View {
        let textStyle = style.text[keyPath: role]
        content
            .font(textStyle.font)
            .foregroundStyle(textStyle.color)
    }
}

/// The label of a response mode: its symbol and its name, in its color.
///
/// The name tells the mode apart without the color, and the symbol only decorates, so assistive technologies
/// read the name.
struct ResponseModeLabel: View {
    @Environment(\.style) private var style
    private let mode: ResponseMode

    init(_ mode: ResponseMode) {
        self.mode = mode
    }

    var body: some View {
        Label {
            Text(Texts.name(of: mode))
        } icon: {
            Image(systemName: style.symbols.responseMode(mode))
                .accessibilityHidden(true)
        }
        .font(style.text.detail.font)
        .foregroundStyle(style.colors.responseMode(mode))
    }
}

/// A mark of a row or of a setting: a symbol in the color of its role. The symbol has no text beside it, so
/// it has a text for assistive technologies that says what it marks.
struct Mark: View {
    /// What a mark says.
    enum Kind {
        /// The setting is picked.
        case picked

        /// At least one setting is picked for the service.
        case hasPicks

        /// The scenario is the default scenario of its service.
        case defaultScenario

        /// The scenario is the error scenario of its service.
        case errorScenario

        /// The plan is the default plan.
        case defaultPlan
    }

    @Environment(\.style) private var style
    private let kind: Kind

    init(_ kind: Kind) {
        self.kind = kind
    }

    var body: some View {
        Image(systemName: symbol)
            .font(style.text.detail.font)
            .foregroundStyle(color)
            .accessibilityLabel(label)
    }

    private var symbol: String {
        switch kind {
        case .picked, .hasPicks: style.symbols.picked
        case .defaultScenario: style.symbols.defaultScenario
        case .errorScenario: style.symbols.errorScenario
        case .defaultPlan: style.symbols.defaultPlan
        }
    }

    private var color: some ShapeStyle {
        switch kind {
        case .picked, .hasPicks: style.colors.picked
        case .defaultScenario: style.colors.defaultScenario
        case .errorScenario: style.colors.errorScenario
        case .defaultPlan: style.colors.defaultPlan
        }
    }

    private var label: String {
        switch kind {
        case .picked: Texts.pickedMark
        case .hasPicks: Texts.hasPicksMark
        case .defaultScenario: Texts.defaultScenarioMark
        case .errorScenario: Texts.errorScenarioMark
        case .defaultPlan: Texts.defaultPlanMark
        }
    }
}

/// The tags of a service or of a plan, as one text.
struct TagsText: View {
    private let tags: Tags

    init(_ tags: Tags) {
        self.tags = tags
    }

    var body: some View {
        Text(Texts.tags(tags.words))
            .textRole(\.tag)
            .accessibilityLabel(Texts.tagsSentence(tags.words))
    }
}

/// A note or an explanation, such as the note of a definition whose identifier an earlier one has.
struct Note: View {
    private let text: String

    init(_ text: String) {
        self.text = text
    }

    /// Creates the note of a definition whose identifier an earlier definition of its kind has.
    init(sharedIdentifierOf definition: Texts.Definition) {
        text = Texts.earlierOneHasIdentifier(definition)
    }

    var body: some View {
        Text(text)
            .textRole(\.note)
    }
}

/// The outcome of a plan: a symbol and a title, and the sentences that say what was applied.
///
/// The symbol and its color say whether everything was applied. The sentences say the same in words, so the
/// color is not the only sign, and assistive technologies read the title and the sentences as one element.
struct OutcomeView: View {
    @Environment(\.style) private var style
    private let isComplete: Bool
    private let title: String
    private let detail: String

    /// Creates the outcome of a plan.
    ///
    /// - Parameters:
    ///   - isComplete: Whether everything of the plan was applied.
    ///   - title: Whether the plan was applied or picked.
    ///   - detail: The sentences about the items of the plan.
    init(isComplete: Bool, title: String, detail: String) {
        self.isComplete = isComplete
        self.title = title
        self.detail = detail
    }

    var body: some View {
        VStack(alignment: .leading, spacing: style.spacing.marks) {
            Label {
                Text(title)
                    .textRole(\.outcomeTitle)
            } icon: {
                Image(systemName: isComplete ? style.symbols.completeOutcome : style.symbols.incompleteOutcome)
                    .foregroundStyle(isComplete ? style.colors.completeOutcome : style.colors.incompleteOutcome)
                    .accessibilityHidden(true)
            }
            Text(detail)
                .textRole(\.detail)
        }
        .accessibilityElement(children: .combine)
    }
}

#if DEBUG
/// Every role of this file in one list, for the previews.
struct RolesPreview: View {
    private let name = "Customers"
    private let pattern = "customer/{id}"
    private let tags = Tags(["crm", "demo"])

    var body: some View {
        List {
            Section {
                ForEach(ResponseMode.allCases, id: \.self) { mode in
                    ResponseModeLabel(mode)
                }
            }
            Section {
                Text(name)
                    .textRole(\.name)
                Text(pattern)
                    .textRole(\.urlPattern)
                Text(Texts.milliseconds(250))
                    .textRole(\.number)
                TagsText(tags)
                Note(sharedIdentifierOf: .service)
            }
            Section {
                LabeledContent(Texts.pickedMark) {
                    Mark(.picked)
                }
                LabeledContent(Texts.defaultScenarioMark) {
                    Mark(.defaultScenario)
                }
                LabeledContent(Texts.errorScenarioMark) {
                    Mark(.errorScenario)
                }
                LabeledContent(Texts.defaultPlanMark) {
                    Mark(.defaultPlan)
                }
            }
            Section {
                OutcomeView(isComplete: true, title: Texts.planWasApplied, detail: Texts.everyItemWasApplied)
                OutcomeView(
                    isComplete: false,
                    title: Texts.planWasPicked,
                    detail: Texts.skippedItem(serviceName: name)
                )
            }
        }
    }
}

#Preview("Roles") {
    RolesPreview()
}

#Preview("Roles, dark appearance") {
    RolesPreview()
        .preferredColorScheme(.dark)
}

#Preview("Roles, largest text size") {
    RolesPreview()
        .dynamicTypeSize(.accessibility5)
}

#Preview("Roles, without color") {
    RolesPreview()
        .grayscale(1)
}
#endif
#endif
