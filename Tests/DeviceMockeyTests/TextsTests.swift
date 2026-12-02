#if os(iOS)
@testable import DeviceMockey
import DeviceMockeyLib
import Testing

/// The texts of the screens, for the requirements "The texts are in English" and "What assistive technologies
/// are told" of the specification `screen-style`, and for the sentences of "The outcome of a plan" of
/// `plans-screen`.
struct TextsTests {
    // Numbers

    @Test(arguments: [(0, "0 ms"), (250, "250 ms"), (60_000, "60,000 ms")])
    func aDelayReadsAsAnEnglishText(milliseconds: Int, text: String) {
        #expect(Texts.milliseconds(milliseconds) == text)
    }

    @Test(arguments: [(0, "No items"), (1, "1 item"), (2, "2 items"), (1_200, "1,200 items")])
    func aNumberOfItemsReadsAsAnEnglishText(count: Int, text: String) {
        #expect(Texts.items(count) == text)
    }

    @Test func aStatusCodeHasNoGrouping() {
        #expect(Texts.statusCode(1_000) == "1000")
    }

    @MainActor @Test func theLabelOfTheStepperOfADelayStatesTheStepOfTheEditor() {
        #expect(Texts.steps(of: 100) == "Steps of 100 ms")
        #expect(Texts.steps(of: DelayEditor.step) == "Steps of 100 ms")
    }

    // The response modes

    @Test func eachResponseModeHasANameOfItsOwn() {
        let names = ResponseMode.allCases.map { Texts.name(of: $0) }

        #expect(names == ["Proxy", "Static", "Dynamic"])
    }

    @Test func theSentencesSayHowAServiceAnswersInEachMode() {
        #expect(Texts.answer(in: .proxy).contains("does not answer"))
        #expect(Texts.answer(in: .proxy).contains("real service"))
        #expect(Texts.answer(in: .static).contains("default scenario answers every request"))
        #expect(Texts.answer(in: .dynamic).contains("matches a request best"))
    }

    @Test func aServiceWithoutScenariosIsSaidToBeForwardedInEveryMode() {
        let sentence = Texts.forwardedWithoutScenario(serviceName: "Orders")

        #expect(sentence == "The requests for Orders are forwarded in every mode, because the service has no scenario.")
    }

    // The outcome of a plan

    @Test func theSentenceAboutASkippedItemNamesItsService() {
        #expect(Texts.skippedItem(serviceName: "Shipping").contains("The item for Shipping was skipped"))
    }

    @Test func theSentenceAboutAnUnresolvedScenarioNameNamesTheScenarioAndItsService() {
        let sentence = Texts.unresolvedScenario(scenarioName: "platinum", serviceName: "Customers")

        #expect(sentence.contains("platinum names no scenario of Customers"))
    }

    @Test func theSentencesOfAnOutcomeAreOneTextWithALineForEach() {
        #expect(Texts.lines(["Every item was applied."]) == "Every item was applied.")
        #expect(Texts.lines(["One.", "Two."]) == "One.\nTwo.")
    }

    // What assistive technologies read on the Plans screen

    @Test func anItemOfAPlanIsReadAsOneSentence() {
        let sentence = Texts.planItem(serviceName: "Customers", mode: .static, scenarioName: "gold customer", delayMillis: 250)

        #expect(sentence == "Customers, static mode, default scenario gold customer, delay 250 ms")
    }

    @Test func anItemWithoutAScenarioNameIsReadWithItsDelayOfZeroAndSaysThatTheDefaultScenarioStays() {
        let sentence = Texts.planItem(serviceName: "Orders", mode: .proxy, scenarioName: nil, delayMillis: 0)

        #expect(sentence == "Orders, proxy mode, delay 0 ms. The default scenario stays as it is.")
    }

    @Test func theButtonsOfAPlanAreReadWithTheNameOfThePlan() {
        #expect(Texts.pick(planNamed: "Gold path") == "Pick Gold path")
        #expect(Texts.apply(planNamed: "Gold path") == "Apply Gold path")
    }

    // A picked setting

    @Test func theSentencesAboutAPickedValueNameTheValueAndTheSettingThatAPlanChanged() {
        #expect(Texts.picked("500 ms", planChanged: .delay) == "500 ms was picked. A plan changed the delay since.")
        #expect(Texts.planChanged(.responseMode) == "A plan changed the response mode since.")
        #expect(Texts.planChanged(.defaultScenario) == "A plan changed the default scenario since.")
    }

    @Test func eachSettingHasTheNameOfItsLabel() {
        #expect(Texts.name(of: .responseMode) == "Response Mode")
        #expect(Texts.name(of: .defaultScenario) == "Default Scenario")
        #expect(Texts.name(of: .delay) == "Delay")
    }

    // The Scenarios screen

    @Test func theCriterionOfAScenarioIsSaidInWords() throws {
        let text = try #require(NonBlankText(rawValue: "ABC123"))

        #expect(Texts.criterion(.text(text)) == "Contains ABC123")
        #expect(Texts.criterion(.rules(source: "{\"rules\": []}")) == "A rule set decides")
        #expect(Texts.criterion(.none) == "No criterion")
    }

    @Test func theNoteOfTheScenariosScreenNamesTheModeOfTheService() {
        let note = Texts.defaultScenarioAnswersInStaticMode(serviceName: "Customers", mode: .dynamic)

        #expect(note == "The default scenario answers in static mode. Customers is in dynamic mode.")
    }

    // What assistive technologies read for the row of a service

    @Test func theRowOfAServiceIsReadAsOneSentence() {
        let sentence = Texts.serviceRow(
            name: "Customers",
            mode: .static,
            defaultScenarioName: "gold",
            delayMillis: 250,
            hasPicks: true
        )

        #expect(sentence == "Customers, static mode, default scenario gold, delay 250 ms, has picks")
    }

    @Test func theRowOfAServiceLeavesOutWhatTheServiceDoesNotHave() {
        let sentence = Texts.serviceRow(
            name: "Orders",
            mode: .proxy,
            defaultScenarioName: nil,
            delayMillis: 0,
            hasPicks: false
        )

        #expect(sentence == "Orders, proxy mode")
    }

    @Test func theRowOfAServiceSaysThatAnEarlierServiceHasItsIdentifier() {
        let sentence = Texts.serviceRow(
            name: "Customers copy",
            mode: .proxy,
            defaultScenarioName: nil,
            delayMillis: 0,
            hasPicks: false,
            sharesIdentifier: true
        )

        #expect(sentence == "Customers copy, proxy mode, an earlier service has this identifier")
    }

    // What assistive technologies read for a mark

    /// The scenario "Mark of the default scenario": a mark is a symbol without a text beside it, so it has a
    /// text that says what it marks.
    @Test func eachMarkHasATextOfItsOwnThatSaysWhatItMarks() {
        let marks = [
            Texts.pickedMark, Texts.hasPicksMark, Texts.defaultScenarioMark, Texts.errorScenarioMark,
            Texts.defaultPlanMark
        ]

        #expect(Texts.defaultScenarioMark == "Default scenario")
        #expect(Set(marks).count == marks.count)
        #expect(marks.allSatisfy { $0.isEmpty == false })
    }

    // Failures

    @Test func theAlertOfAFailureIsTitledWithWhatWasTried() {
        let failure = Failure(title: Texts.couldNotPickDelay, message: "No service has the identifier svc-gone.")

        #expect(Texts.alertTitle(for: failure) == "Could Not Pick the Delay")
        #expect(Texts.alertTitle(for: nil).isEmpty)
    }

    // Definitions that share an identifier

    @Test func theNoteAboutASharedIdentifierNamesTheKindOfDefinition() {
        #expect(Texts.earlierOneHasIdentifier(.service) == "An earlier service has this identifier.")
        #expect(Texts.earlierOneHasIdentifier(.scenario) == "An earlier scenario has this identifier.")
        #expect(Texts.earlierOneHasIdentifier(.plan) == "An earlier plan has this identifier.")
    }
}
#endif
