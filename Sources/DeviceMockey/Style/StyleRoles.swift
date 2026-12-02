#if os(iOS)
import DeviceMockeyLib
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

extension View {
    /// Dims content while the person cannot use it, such as the row of a scenario that cannot be chosen.
    ///
    /// The texts of a row have the colors of their roles, so the system does not dim them by itself when the
    /// button of the row is disabled.
    func dimmedWhenUnavailable() -> some View {
        modifier(UnavailableModifier())
    }
}

private struct UnavailableModifier: ViewModifier {
    @Environment(\.style) private var style
    @Environment(\.isEnabled) private var isEnabled

    func body(content: Content) -> some View {
        content
            .opacity(isEnabled ? 1 : style.colors.unavailableOpacity)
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

/// Lays a label out as its symbol and its title side by side, with the spacing of the style between them.
///
/// A list gives the symbol of a label a column of its own, which is right for a row that is a label and too
/// wide for a detail inside a row. This style keeps the two together wherever the label stands.
private struct InlineLabelStyle: LabelStyle {
    @Environment(\.style) private var style

    func makeBody(configuration: Configuration) -> some View {
        HStack(alignment: .firstTextBaseline, spacing: style.spacing.marks) {
            configuration.icon
            configuration.title
        }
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
        .labelStyle(InlineLabelStyle())
        .font(style.text.detail.font)
        .foregroundStyle(style.colors.responseMode(mode))
    }
}

/// The name of the default scenario of a service, with the symbol of the default scenario before it.
///
/// The symbol only decorates here: a screen that shows the label says in words that the name is that of the
/// default scenario, or it reads the row as one sentence.
struct DefaultScenarioLabel: View {
    @Environment(\.style) private var style
    private let name: String

    init(_ name: String) {
        self.name = name
    }

    var body: some View {
        Label {
            Text(name)
        } icon: {
            Image(systemName: style.symbols.defaultScenario)
                .accessibilityHidden(true)
        }
        .labelStyle(InlineLabelStyle())
        .textRole(\.detail)
    }
}

/// A delay in milliseconds, with its unit.
struct DelayText: View {
    private let milliseconds: Int

    init(milliseconds: Int) {
        self.milliseconds = milliseconds
    }

    var body: some View {
        Text(Texts.milliseconds(milliseconds))
            .textRole(\.number)
    }
}

/// The status code of a scenario, in the color of its range. The number itself says what the color says.
struct StatusCodeText: View {
    @Environment(\.style) private var style
    private let code: Int

    init(_ code: Int) {
        self.code = code
    }

    var body: some View {
        Text(Texts.statusCode(code))
            .font(style.text.number.font)
            .foregroundStyle(style.colors.statusCode(code))
    }
}

/// The name of a setting of a service, with the mark of a pick when the setting is picked: side by side, or
/// the mark below the name at the accessibility text sizes. Assistive technologies read the two as one
/// element.
struct SettingLabel: View {
    @Environment(\.style) private var style
    @Environment(\.dynamicTypeSize) private var typeSize
    private let title: String
    private let isPicked: Bool

    init(_ title: String, isPicked: Bool) {
        self.title = title
        self.isPicked = isPicked
    }

    var body: some View {
        let layout = typeSize.isAccessibilitySize
            ? AnyLayout(VStackLayout(alignment: .leading, spacing: style.spacing.lines))
            : AnyLayout(HStackLayout(alignment: .firstTextBaseline, spacing: style.spacing.marks))
        layout {
            Text(title)
            if isPicked {
                Mark(.picked)
            }
        }
        .accessibilityElement(children: .combine)
    }
}

/// The lines of a row, one above the other.
struct RowLines<Content: View>: View {
    @Environment(\.style) private var style
    private let content: Content

    init(@ViewBuilder content: () -> Content) {
        self.content = content()
    }

    var body: some View {
        VStack(alignment: .leading, spacing: style.spacing.lines) {
            content
        }
    }
}

/// Details of a row that stand side by side, or one above the other where they do not fit side by side, as
/// at a large text size.
struct DetailLine<Content: View>: View {
    @Environment(\.style) private var style
    private let content: Content

    init(@ViewBuilder content: () -> Content) {
        self.content = content()
    }

    var body: some View {
        ViewThatFits(in: .horizontal) {
            HStack(spacing: style.spacing.items) {
                content
            }
            VStack(alignment: .leading, spacing: style.spacing.lines) {
                content
            }
        }
    }
}

/// A value with its unit after it, such as the field of a delay with `ms`.
struct ValueWithUnit<Value: View>: View {
    @Environment(\.style) private var style
    private let unit: String
    private let value: Value

    init(unit: String, @ViewBuilder value: () -> Value) {
        self.unit = unit
        self.value = value()
    }

    var body: some View {
        HStack(alignment: .firstTextBaseline, spacing: style.spacing.marks) {
            value
            Text(unit)
                .textRole(\.detail)
        }
    }
}

/// A label and its value: side by side with the value at the trailing edge, or one above the other where
/// the two do not fit side by side, as at a large text size or with a long value.
struct LabeledValue<Label: View, Value: View>: View {
    @Environment(\.style) private var style
    private let alignment: VerticalAlignment
    private let label: Label
    private let value: Value

    /// Creates a label with its value.
    ///
    /// - Parameters:
    ///   - alignment: How the two are aligned where they stand side by side. Texts share a baseline, which is
    ///     the default. A control, such as a stepper, is centered on its label.
    ///   - value: The value.
    ///   - label: The label.
    init(
        alignment: VerticalAlignment = .firstTextBaseline,
        @ViewBuilder value: () -> Value,
        @ViewBuilder label: () -> Label
    ) {
        self.alignment = alignment
        self.label = label()
        self.value = value()
    }

    var body: some View {
        ViewThatFits(in: .horizontal) {
            HStack(alignment: alignment, spacing: style.spacing.items) {
                label
                // The spacer adds no length of its own, so the spacing of the row is the spacing of the style.
                Spacer(minLength: 0)
                value
            }
            VStack(alignment: .leading, spacing: style.spacing.lines) {
                label
                value
            }
        }
    }
}

/// A label and a text as its value, which assistive technologies read as one element.
struct LabeledText: View {
    private let label: String
    private let value: String
    private let role: KeyPath<Style.TextStyles, Style.TextStyle>

    /// Creates a label with a text as its value.
    ///
    /// - Parameters:
    ///   - label: The label.
    ///   - value: The value.
    ///   - role: The text role of the value.
    init(_ label: String, value: String, role: KeyPath<Style.TextStyles, Style.TextStyle> = \.value) {
        self.label = label
        self.value = value
        self.role = role
    }

    var body: some View {
        LabeledValue {
            Text(value)
                .textRole(role)
        } label: {
            Text(label)
        }
        .accessibilityElement(children: .combine)
    }
}

/// A name and the marks that belong to it: side by side with the marks at the trailing edge, or the marks
/// below the name at the accessibility text sizes, where the name needs the whole width.
struct MarkedName<Marks: View>: View {
    @Environment(\.style) private var style
    @Environment(\.dynamicTypeSize) private var typeSize
    private let name: String
    private let marks: Marks

    init(_ name: String, @ViewBuilder marks: () -> Marks) {
        self.name = name
        self.marks = marks()
    }

    var body: some View {
        let layout = typeSize.isAccessibilitySize
            ? AnyLayout(VStackLayout(alignment: .leading, spacing: style.spacing.lines))
            : AnyLayout(HStackLayout(alignment: .firstTextBaseline, spacing: style.spacing.items))
        layout {
            Text(name)
                .textRole(\.name)
                .frame(maxWidth: .infinity, alignment: .leading)
            HStack(spacing: style.spacing.marks) {
                marks
            }
        }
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

/// The header of a section that names a definition, such as the service of a list of scenarios.
///
/// A list of a system without Liquid Glass shows its headers in capital letters. A name is shown as the
/// definitions state it, so this header keeps its letters as they are.
struct DefinitionHeader: View {
    private let name: String

    /// Creates the header for the name of a definition.
    init(_ name: String) {
        self.name = name
    }

    var body: some View {
        Text(name)
            .textCase(nil)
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
            .labelStyle(InlineLabelStyle())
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
                LabeledValue {
                    Mark(.picked)
                } label: {
                    Text(Texts.pickedMark)
                }
                LabeledValue {
                    Mark(.defaultScenario)
                } label: {
                    Text(Texts.defaultScenarioMark)
                }
                LabeledValue {
                    Mark(.errorScenario)
                } label: {
                    Text(Texts.errorScenarioMark)
                }
                LabeledValue {
                    Mark(.defaultPlan)
                } label: {
                    Text(Texts.defaultPlanMark)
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
