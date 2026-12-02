#if os(iOS)
import DeviceMockeyLib
import SwiftUI

/// The look of the screens: the colors, the text styles, the spacing, the symbols, and the styles of the
/// buttons, each under the name of the role that it plays.
///
/// This file is the one place that states a value of the look. A screen and a component name a role, and they
/// state no color, no font, no spacing value, no name of a symbol, and no style of a button themselves. The
/// views and the modifiers of `StyleRoles.swift` give a role to a component.
///
/// The style is internal to the module, so an app can neither read it nor replace it. A preview or a test can
/// put another style into the environment, which is the way to explore the look.
struct Style: Hashable, Sendable {
    /// The tint of the controls. The view sets it on its tabs, so the accent color of an app has no say.
    var tint: Color

    /// The colors of the marks.
    var colors: Colors

    /// The text styles.
    var text: TextStyles

    /// The spacing between the parts of a screen.
    var spacing: Spacing

    /// The names of the symbols.
    var symbols: Symbols
}

extension Style {
    /// The style of the screens.
    ///
    /// Its colors are colors of the system, which follow the light and the dark appearance and the Increase
    /// Contrast setting. Its text styles are Dynamic Type text styles of the system font, which follow the
    /// text size that the person set, and none of them states a size.
    static let standard = Style(
        tint: .indigo,
        colors: Colors(
            proxyMode: .gray,
            staticMode: .blue,
            dynamicMode: .purple,
            picked: .orange,
            defaultScenario: .indigo,
            defaultPlan: .indigo,
            errorScenario: .red,
            destructiveAction: .red,
            completeOutcome: .green,
            incompleteOutcome: .orange,
            successStatus: .green,
            redirectStatus: .blue,
            clientErrorStatus: .orange,
            serverErrorStatus: .red,
            otherStatus: .gray,
            unavailableOpacity: 0.4
        ),
        text: TextStyles(
            name: TextStyle(font: .body, color: .primary),
            detail: TextStyle(font: .subheadline, color: .secondary),
            value: TextStyle(font: .body, color: .secondary),
            number: TextStyle(font: .subheadline.monospacedDigit(), color: .secondary),
            urlPattern: TextStyle(font: .footnote.monospaced(), color: .secondary),
            note: TextStyle(font: .footnote, color: .secondary),
            tag: TextStyle(font: .caption, color: .secondary),
            outcomeTitle: TextStyle(font: .headline, color: .primary)
        ),
        spacing: Spacing(lines: 2, marks: 4, items: 8, groups: 16),
        symbols: Symbols(
            proxyMode: "arrow.up.forward",
            staticMode: "doc.text",
            dynamicMode: "arrow.triangle.branch",
            picked: "pin.fill",
            defaultScenario: "checkmark",
            defaultPlan: "star.fill",
            errorScenario: "exclamationmark.triangle",
            completeOutcome: "checkmark.circle.fill",
            incompleteOutcome: "exclamationmark.triangle.fill",
            servicesFlow: "server.rack",
            plansFlow: "list.bullet.clipboard",
            picksFlow: "pin",
            scenarios: "list.bullet",
            hideKeyboard: "keyboard.chevron.compact.down"
        )
    )
}

extension EnvironmentValues {
    /// The style of the screens. The default is one constant, so reading it creates no value.
    @Entry var style = Style.standard
}

// MARK: - Colors

extension Style {
    /// The colors of the style, by their roles. A color is never the only sign of what it tells: each role
    /// that has a color also has a symbol or a text.
    struct Colors: Hashable, Sendable {
        /// The color of the proxy mode.
        var proxyMode: Color

        /// The color of the static mode.
        var staticMode: Color

        /// The color of the dynamic mode.
        var dynamicMode: Color

        /// The color of the mark of a picked setting.
        var picked: Color

        /// The color of the mark of the default scenario.
        var defaultScenario: Color

        /// The color of the mark of the default plan.
        var defaultPlan: Color

        /// The color of the mark of the error scenario.
        var errorScenario: Color

        /// The color of a button that destroys something, such as the one that resets the picks.
        var destructiveAction: Color

        /// The color of the outcome of a plan of which everything was applied.
        var completeOutcome: Color

        /// The color of the outcome of a plan with skipped items or with unresolved scenario names.
        var incompleteOutcome: Color

        /// The color of a status code from 200 to 299.
        var successStatus: Color

        /// The color of a status code from 300 to 399.
        var redirectStatus: Color

        /// The color of a status code from 400 to 499.
        var clientErrorStatus: Color

        /// The color of a status code from 500 to 599.
        var serverErrorStatus: Color

        /// The color of every other status code.
        var otherStatus: Color

        /// How opaque content is that the person cannot use, from 0 to 1. A row whose identifier an earlier
        /// definition has is dimmed with it, as the system dims a control that is disabled.
        var unavailableOpacity: Double

        /// Returns the color of a response mode.
        func responseMode(_ mode: ResponseMode) -> Color {
            switch mode {
            case .proxy: proxyMode
            case .static: staticMode
            case .dynamic: dynamicMode
            }
        }

        /// Returns the color of the status code of a scenario.
        func statusCode(_ code: Int) -> Color {
            switch code {
            case 200..<300: successStatus
            case 300..<400: redirectStatus
            case 400..<500: clientErrorStatus
            case 500..<600: serverErrorStatus
            default: otherStatus
            }
        }
    }
}

// MARK: - Text styles

extension Style {
    /// The look of a text: a font in a Dynamic Type text style, and a color.
    struct TextStyle: Hashable, Sendable {
        /// The font, which follows the text size that the person set.
        var font: Font

        /// The color of the text.
        var color: Color
    }

    /// The text styles of the style, by their roles.
    struct TextStyles: Hashable, Sendable {
        /// The name of a service, of a scenario, or of a plan.
        var name: TextStyle

        /// A detail of a row, such as the name of a default scenario.
        var detail: TextStyle

        /// The value of a setting beside its label, such as the name of the default scenario.
        var value: TextStyle

        /// A number, such as a delay or a status code.
        var number: TextStyle

        /// A URL pattern or a URL.
        var urlPattern: TextStyle

        /// A note or an explanation.
        var note: TextStyle

        /// The tags of a service or of a plan.
        var tag: TextStyle

        /// The title of the outcome of a plan.
        var outcomeTitle: TextStyle
    }
}

// MARK: - Spacing

extension Style {
    /// The spacing of the style in points, by its roles.
    struct Spacing: Hashable, Sendable {
        /// Between the lines of a row.
        var lines: CGFloat

        /// Between a symbol and its text, and between marks.
        var marks: CGFloat

        /// Between the parts of a row that stand side by side, and between buttons.
        var items: CGFloat

        /// Between groups of content, such as the buttons of a plan and its outcome.
        var groups: CGFloat
    }
}

// MARK: - Symbols

extension Style {
    /// The names of the symbols of the style, by their roles. Each is the name of a symbol of the system.
    struct Symbols: Hashable, Sendable {
        /// The symbol of the proxy mode.
        var proxyMode: String

        /// The symbol of the static mode.
        var staticMode: String

        /// The symbol of the dynamic mode.
        var dynamicMode: String

        /// The mark of a picked setting.
        var picked: String

        /// The mark of the default scenario.
        var defaultScenario: String

        /// The mark of the default plan.
        var defaultPlan: String

        /// The mark of the error scenario.
        var errorScenario: String

        /// The symbol of the outcome of a plan of which everything was applied.
        var completeOutcome: String

        /// The symbol of the outcome of a plan with skipped items or with unresolved scenario names.
        var incompleteOutcome: String

        /// The symbol of the Services flow: of its tab, and of the screen that says that there are no services.
        var servicesFlow: String

        /// The symbol of the Plans flow: of its tab, and of the screen that says that there are no plans.
        var plansFlow: String

        /// The symbol of the Picks flow: of its tab, and of the screen that says that nothing is picked.
        var picksFlow: String

        /// The symbol of the screen that says that a service has no scenario.
        var scenarios: String

        /// The symbol of the action that puts the keyboard away.
        var hideKeyboard: String

        /// Every name of a symbol that the style holds.
        var all: [String] {
            [
                proxyMode, staticMode, dynamicMode, picked, defaultScenario, defaultPlan, errorScenario,
                completeOutcome, incompleteOutcome, servicesFlow, plansFlow, picksFlow, scenarios, hideKeyboard
            ]
        }

        /// Returns the symbol of a response mode.
        func responseMode(_ mode: ResponseMode) -> String {
            switch mode {
            case .proxy: proxyMode
            case .static: staticMode
            case .dynamic: dynamicMode
            }
        }
    }
}

// MARK: - Buttons

extension Style {
    /// The roles of the buttons of the screens.
    enum ButtonRole: Hashable, Sendable {
        /// The action that a screen offers first, such as picking a plan.
        case primary

        /// An action beside the primary one, such as applying a plan.
        case secondary

        /// An action that destroys something, such as resetting the picks. The button has the color of the
        /// style for such an action, and the button itself states the destructive role of SwiftUI.
        case destructive
    }
}

extension View {
    /// Gives a button the look of its role: a glass button style on a system that has Liquid Glass, and a
    /// bordered button style on an earlier one. The button is at the same place and does the same on both.
    func buttonRole(_ role: Style.ButtonRole) -> some View {
        modifier(ButtonRoleModifier(role: role))
    }
}

/// Maps the role of a button to a button style of the system. Together with `ButtonRow`, it holds the only
/// availability checks of the module.
private struct ButtonRoleModifier: ViewModifier {
    @Environment(\.style) private var style
    let role: Style.ButtonRole

    func body(content: Content) -> some View {
        if #available(iOS 26, *) {
            switch role {
            case .primary:
                content.buttonStyle(.glassProminent)
            case .secondary:
                content.buttonStyle(.glass)
            case .destructive:
                content.buttonStyle(.glass).tint(style.colors.destructiveAction)
            }
        } else {
            switch role {
            case .primary:
                content.buttonStyle(.borderedProminent)
            case .secondary:
                content.buttonStyle(.bordered)
            case .destructive:
                content.buttonStyle(.bordered).tint(style.colors.destructiveAction)
            }
        }
    }
}

/// Lays buttons out side by side, or one above the other where they do not fit side by side.
///
/// On a system that has Liquid Glass, the buttons are one group of glass. Glass does not sample other glass,
/// so buttons that stand together belong into one container.
struct ButtonRow<Content: View>: View {
    @Environment(\.style) private var style
    private let content: Content

    init(@ViewBuilder content: () -> Content) {
        self.content = content()
    }

    var body: some View {
        if #available(iOS 26, *) {
            GlassEffectContainer(spacing: style.spacing.items) {
                buttons
            }
        } else {
            buttons
        }
    }

    private var buttons: some View {
        ViewThatFits(in: .horizontal) {
            HStack(spacing: style.spacing.items) {
                content
            }
            VStack(alignment: .leading, spacing: style.spacing.items) {
                content
            }
        }
    }
}

#if DEBUG
/// One button of each role side by side, for the preview.
struct ButtonRolesPreview: View {
    @Environment(\.style) private var style

    var body: some View {
        ButtonRow {
            Button(Texts.pickPlan) {}
                .buttonRole(.primary)
            Button(Texts.applyPlan) {}
                .buttonRole(.secondary)
            Button(Texts.resetAllPicks, role: .destructive) {}
                .buttonRole(.destructive)
        }
        .padding()
        .tint(style.tint)
    }
}

#Preview("Buttons") {
    ButtonRolesPreview()
}
#endif
#endif
