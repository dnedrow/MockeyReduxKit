#if os(iOS)
import DeviceMockeyLib
import Foundation

/// The texts of the screens, in English.
///
/// Every text that a screen states is a constant or a function of this file. A screen gives SwiftUI these
/// strings and no literal. SwiftUI shows a `String` as it is and looks nothing up, so no text comes from the
/// localizations of the app, whatever language the app runs in.
///
/// The names and the texts of definitions are no texts of the screens. A screen shows them as the definitions
/// state them.
enum Texts {
    /// The locale of the texts. The numbers of the texts are formatted for it, and the view sets it for its
    /// content.
    static let locale = Locale(identifier: "en_US")

    /// Returns a number with the grouping of the locale of the texts, such as `60,000`.
    static func number(_ value: Int) -> String {
        value.formatted(.number.locale(locale))
    }
}

// MARK: - Tabs and screens

extension Texts {
    static let servicesTab = "Services"
    static let plansTab = "Plans"
    static let picksTab = "Picks"

    static let servicesTitle = "Services"
    static let serviceSettingsTitle = "Service Settings"
    static let scenariosTitle = "Scenarios"
    static let plansTitle = "Plans"
    static let picksTitle = "Reset Picks"

    /// The action that closes the view when an app presents it.
    static let done = "Done"

    /// The action that puts the keyboard away. It is no Done action, which closes the view.
    static let hideKeyboard = "Hide Keyboard"
}

// MARK: - Response modes

extension Texts {
    /// Returns the name of a response mode, as a picker and a row show it.
    static func name(of mode: ResponseMode) -> String {
        switch mode {
        case .proxy: "Proxy"
        case .static: "Static"
        case .dynamic: "Dynamic"
        }
    }

    /// Returns the words for a response mode inside a sentence, such as `static mode`.
    static func phrase(for mode: ResponseMode) -> String {
        switch mode {
        case .proxy: "proxy mode"
        case .static: "static mode"
        case .dynamic: "dynamic mode"
        }
    }

    /// Returns the sentences that say how a service with scenarios answers in a response mode.
    static func answer(in mode: ResponseMode) -> String {
        switch mode {
        case .proxy: "The engine does not answer. The requests are meant for the real service."
        case .static: "The default scenario answers every request."
        case .dynamic: "The scenario that matches a request best answers."
        }
    }

    /// Returns the sentence that says how a service without scenarios answers.
    static func forwardedWithoutScenario(serviceName: String) -> String {
        "The requests for \(serviceName) are forwarded in every mode, because the service has no scenario."
    }
}

// MARK: - Services

extension Texts {
    /// The prompt of the search field of the Services screen.
    static let searchPrompt = "Name, URL, or tag"

    static let noServicesTitle = "No Services"
    static let noServicesDescription = "Services come with a definitions document that the app imports."

    /// What a screen of a service says when the definitions no longer hold the service. The stack drops such
    /// a screen, so the text shows while the screen goes away.
    static let serviceIsGoneTitle = "Service Is Gone"
    static let serviceIsGoneDescription = "The current definitions no longer hold this service."

    static let mockURLPattern = "Mock URL Pattern"
    static let realURLs = "Real URLs"

    /// The mark of the real URL that is the default.
    static let defaultRealURL = "Default"

    static let tagsLabel = "Tags"

    /// Returns the tags of a definition as one text, such as `crm, demo`.
    static func tags(_ words: [String]) -> String {
        words.joined(separator: ", ")
    }

    /// Returns what assistive technologies read for the tags of a definition.
    static func tagsSentence(_ words: [String]) -> String {
        "\(tagsLabel): \(tags(words))"
    }

    /// Returns what assistive technologies read for the row of a service, as one element: the name, the mode
    /// in which the service is handled, the default scenario, the delay, and whether the service has picks.
    ///
    /// - Parameters:
    ///   - name: The name of the service.
    ///   - mode: The mode in which the service is handled.
    ///   - defaultScenarioName: The name of the default scenario, or `nil` for a service without scenarios.
    ///   - delayMillis: The delay of the service. A delay of 0 is left out.
    ///   - hasPicks: Whether a setting is picked for the service.
    ///   - sharesIdentifier: Whether an earlier service has the identifier of the service.
    static func serviceRow(
        name: String,
        mode: ResponseMode,
        defaultScenarioName: String?,
        delayMillis: Int,
        hasPicks: Bool,
        sharesIdentifier: Bool = false
    ) -> String {
        var parts = [name, phrase(for: mode)]
        if let defaultScenarioName {
            parts.append("default scenario \(defaultScenarioName)")
        }
        if delayMillis > 0 {
            parts.append("delay \(milliseconds(delayMillis))")
        }
        if hasPicks {
            parts.append("has picks")
        }
        if sharesIdentifier {
            parts.append("an earlier service has this identifier")
        }
        return parts.joined(separator: ", ")
    }
}

// MARK: - Settings of a service

extension Texts {
    static let responseMode = "Response Mode"
    static let defaultScenario = "Default Scenario"
    static let delay = "Delay"

    /// What stands in the place of the default scenario for a service without scenarios.
    static let noDefaultScenario = "None"

    /// The unit of a delay.
    static let millisecondsUnit = "ms"

    /// What assistive technologies read for the field of a delay.
    static let delayInMilliseconds = "Delay in milliseconds"

    /// Returns a delay with its unit, such as `250 ms`.
    static func milliseconds(_ value: Int) -> String {
        "\(number(value)) \(millisecondsUnit)"
    }

    /// Returns the label of the stepper of a delay, such as `Steps of 100 ms`.
    static func steps(of milliseconds: Int) -> String {
        "Steps of \(Texts.milliseconds(milliseconds))"
    }

    /// A setting of a service that can be picked, for the sentences about a pick.
    enum Setting {
        case responseMode
        case defaultScenario
        case delay

        fileprivate var phrase: String {
            switch self {
            case .responseMode: "the response mode"
            case .defaultScenario: "the default scenario"
            case .delay: "the delay"
            }
        }
    }

    /// Returns the name of a setting, as its label shows it.
    static func name(of setting: Setting) -> String {
        switch setting {
        case .responseMode: responseMode
        case .defaultScenario: defaultScenario
        case .delay: delay
        }
    }

    /// Returns the sentence that says that a plan was applied after a setting was picked.
    static func planChanged(_ setting: Setting) -> String {
        "A plan changed \(setting.phrase) since."
    }

    /// Returns the sentences that say which value was picked for a setting, and that a plan changed the
    /// setting since.
    static func picked(_ value: String, planChanged setting: Setting) -> String {
        "\(value) was picked. \(planChanged(setting))"
    }
}

// MARK: - Marks

extension Texts {
    /// What assistive technologies read for the mark of a picked setting.
    static let pickedMark = "Picked"

    /// What assistive technologies read for the mark of a service that has picks.
    static let hasPicksMark = "Has picks"

    static let defaultScenarioMark = "Default scenario"
    static let errorScenarioMark = "Error scenario"
    static let defaultPlanMark = "Default plan"
}

// MARK: - Scenarios

extension Texts {
    static let noScenariosTitle = "No Scenarios"

    /// Returns the sentence that says that a service has no scenario.
    static func hasNoScenario(serviceName: String) -> String {
        "\(serviceName) has no scenario."
    }

    /// Returns the status code of a scenario as a text. A status code has no grouping.
    static func statusCode(_ code: Int) -> String {
        String(code)
    }

    /// Returns what a request must contain for a scenario to answer it in dynamic mode. The text of a rule
    /// set is left out.
    static func criterion(_ criterion: MatchCriterion) -> String {
        switch criterion {
        case .none: "No criterion"
        case .text(let text): "Contains \(text.rawValue)"
        case .rules: "A rule set decides"
        }
    }

    /// Returns the sentences that say when the default scenario answers, for a service that is not handled in
    /// static mode.
    static func defaultScenarioAnswersInStaticMode(serviceName: String, mode: ResponseMode) -> String {
        "The default scenario answers in static mode. \(serviceName) is in \(phrase(for: mode))."
    }
}

// MARK: - Plans

extension Texts {
    static let noPlansTitle = "No Plans"
    static let noPlansDescription = "Plans come with a definitions document that the app imports."

    /// Returns the number of the items of a plan, such as `2 items`.
    static func items(_ count: Int) -> String {
        switch count {
        case 0: "No items"
        case 1: "1 item"
        default: "\(number(count)) items"
        }
    }

    static let planHasNoItems = "This plan has no items."

    /// What an item says that states no scenario name.
    static let defaultScenarioStays = "The default scenario stays as it is."

    static let pickPlan = "Pick"
    static let applyPlan = "Apply"

    /// Returns what assistive technologies read for the button that picks a plan, such as `Pick Gold path`.
    /// Every plan has such a button, so the name tells them apart.
    static func pick(planNamed name: String) -> String {
        "\(pickPlan) \(name)"
    }

    /// Returns what assistive technologies read for the button that applies a plan, such as
    /// `Apply Gold path`.
    static func apply(planNamed name: String) -> String {
        "\(applyPlan) \(name)"
    }

    /// Returns what assistive technologies read for an item of a plan, as one element: the name of the
    /// service, the response mode, the scenario name, and the delay. A delay of 0 is said too, because the
    /// item gives it to the service.
    ///
    /// - Parameters:
    ///   - serviceName: The name of the service that the item is for.
    ///   - mode: The response mode that the item gives to the service.
    ///   - scenarioName: The name of the scenario that the item makes the default scenario, or `nil` for an
    ///     item that leaves the default scenario as it is.
    ///   - delayMillis: The delay that the item gives to the service.
    static func planItem(serviceName: String, mode: ResponseMode, scenarioName: String?, delayMillis: Int) -> String {
        var parts = [serviceName, phrase(for: mode)]
        if let scenarioName {
            parts.append("default scenario \(scenarioName)")
        }
        parts.append("delay \(milliseconds(delayMillis))")
        let item = parts.joined(separator: ", ")
        return scenarioName == nil ? "\(item). \(defaultScenarioStays)" : item
    }

    /// What differs between applying and picking a plan.
    static let plansExplanation = """
        A plan that is applied is not remembered, and it lasts until the app ends at the latest. A plan that \
        is picked is remembered until the picks are reset or a document is imported.
        """

    static let planWasApplied = "The plan was applied."
    static let planWasPicked = "The plan was picked."
    static let everyItemWasApplied = "Every item was applied."

    /// Returns the sentence about an item that was skipped.
    static func skippedItem(serviceName: String) -> String {
        "The item for \(serviceName) was skipped, because no service has that name."
    }

    /// Returns the sentence about a scenario name that named no scenario of its service.
    static func unresolvedScenario(scenarioName: String, serviceName: String) -> String {
        "\(scenarioName) names no scenario of \(serviceName), so the service kept its default scenario."
    }

    /// Returns sentences as one text, each on a line of its own.
    static func lines(_ sentences: [String]) -> String {
        sentences.joined(separator: "\n")
    }
}

// MARK: - Picks

extension Texts {
    static let nothingPickedTitle = "Nothing Is Picked"
    static let nothingPickedDescription = """
        Settings that are picked on the Services tab and plans that are picked on the Plans tab are listed \
        here.
        """

    /// What a reset does, and how long picks are remembered.
    static let picksExplanation = """
        Picks are remembered until they are reset or a document is imported. A reset takes all of them back. \
        The settings that an applied plan gave to services stay.
        """

    static let resetAllPicks = "Reset All Picks"
    static let resetConfirmationTitle = "Reset all picks?"
    static let resetConfirmationMessage = "A reset takes every pick back. It cannot be undone."
    static let cancel = "Cancel"
}

// MARK: - Definitions that share an identifier

extension Texts {
    /// A kind of definition, for the note about a shared identifier.
    enum Definition {
        case service
        case scenario
        case plan
    }

    /// Returns the note of a definition whose identifier an earlier definition of its kind has. The store
    /// looks a definition up by its identifier and takes the first, so the later one cannot be used.
    static func earlierOneHasIdentifier(_ definition: Definition) -> String {
        switch definition {
        case .service: "An earlier service has this identifier."
        case .scenario: "An earlier scenario has this identifier."
        case .plan: "An earlier plan has this identifier."
        }
    }
}

// MARK: - Failures

extension Texts {
    static let couldNotPickResponseMode = "Could Not Pick the Response Mode"
    static let couldNotPickDefaultScenario = "Could Not Pick the Default Scenario"
    static let couldNotPickDelay = "Could Not Pick the Delay"
    static let couldNotApplyPlan = "Could Not Apply the Plan"
    static let couldNotPickPlan = "Could Not Pick the Plan"
    static let couldNotResetPicks = "Could Not Reset the Picks"

    /// The action that closes the alert of a failure.
    static let acknowledge = "OK"

    /// Returns the title of the alert of a failure, which says what was tried. The alert is shown for a
    /// failure only, so it has no title without one.
    static func alertTitle(for failure: Failure?) -> String {
        failure?.title ?? ""
    }
}

#if DEBUG
// MARK: - Previews

extension Texts {
    /// The button of a preview that presents the view over itself, as an app does.
    static let showScreens = "Show the Screens"
}
#endif
#endif
