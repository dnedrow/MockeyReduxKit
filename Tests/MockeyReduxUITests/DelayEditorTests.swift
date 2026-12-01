#if os(iOS)
@testable import MockeyReduxUI
import Testing

/// The editor of a delay, for the requirement "Picking a delay" of the specification `service-screens`.
///
/// The editor of each test has a short pause, and the picks go to a recorder in the place of a store.
@MainActor
struct DelayEditorTests {
    /// Records the delays that an editor picks, in the place of a store.
    @MainActor
    private final class Recorder {
        /// The delays that the editor picked, also the ones whose pick failed.
        private(set) var picks = [Int]()

        /// The delays whose pick fails.
        var failing = Set<Int>()

        /// What happens while a pick is under way, such as a change by the person.
        var duringPick: (() -> Void)?

        func pick(_ delay: Int) -> Bool {
            picks.append(delay)
            duringPick?()
            return failing.contains(delay) == false
        }
    }

    private let recorder = Recorder()

    /// Returns an editor for a service with the delay, which picks into the recorder.
    private func editor(delay: Int, pause: Duration = .milliseconds(10)) -> DelayEditor {
        DelayEditor(delay: delay, pause: pause) { [recorder] in recorder.pick($0) }
    }

    // Picking a delay

    /// The scenario "A delay is set".
    @Test func aDelayThatThePersonSetIsPickedAfterThePause() async {
        let editor = editor(delay: 250)

        editor.edit(500)

        #expect(editor.draft == 500)
        #expect(recorder.picks.isEmpty)

        await editor.settle()

        #expect(recorder.picks == [500])
        #expect(editor.draft == 500)
        #expect(editor.text == "500")
    }

    /// The scenario "A value that is reached in several steps".
    @Test func aValueThatIsReachedInSeveralStepsIsPickedOnce() async {
        let editor = editor(delay: 0)

        editor.stepUp()
        editor.stepUp()
        editor.stepUp()
        await editor.settle()

        #expect(editor.draft == 300)
        #expect(recorder.picks == [300])
    }

    /// The scenario "A value above the range".
    @Test func aValueAboveTheRangeIsBroughtIntoTheRangeAndPicked() async {
        let editor = editor(delay: 250)

        editor.text = "70000"

        #expect(editor.draft == 60_000)

        await editor.settle()

        #expect(editor.text == "60000")
        #expect(recorder.picks == [60_000])
    }

    /// The scenario "The value that the service has".
    @Test func noPickIsMadeForTheValueThatTheServiceHas() async {
        let editor = editor(delay: 250)

        editor.edit(300)
        editor.edit(250)
        await editor.settle()

        #expect(editor.draft == 250)
        #expect(recorder.picks.isEmpty)
    }

    /// The scenario "A delay of the definitions above the range".
    @Test func aDelayOfTheDefinitionsAboveTheRangeIsShownAndNotPickedUntilThePersonChangesIt() async {
        let editor = editor(delay: 120_000)

        #expect(editor.draft == 120_000)
        #expect(editor.text == "120000")
        #expect(editor.canStepUp == false)
        #expect(editor.canStepDown)

        await editor.settle()

        #expect(recorder.picks.isEmpty)

        editor.stepDown()
        await editor.settle()

        #expect(editor.draft == 60_000)
        #expect(recorder.picks == [60_000])
    }

    // A pick that fails

    @Test func aPickThatFailsPutsTheDraftBackToTheDelayOfTheService() async {
        recorder.failing = [500]
        let editor = editor(delay: 250)

        editor.edit(500)
        await editor.settle()

        #expect(recorder.picks == [500])
        #expect(editor.draft == 250)
        #expect(editor.text == "250")
    }

    @Test func aPickThatFailsLeavesADraftThatThePersonChangedInTheMeantime() async {
        recorder.failing = [500]
        let editor = editor(delay: 250)
        recorder.duringPick = { [recorder] in
            recorder.duringPick = nil
            editor.edit(600)
        }

        editor.edit(500)
        await editor.settle()

        #expect(recorder.picks == [500, 600])
        #expect(editor.draft == 600)
    }

    @Test func afterAPickThatFailedTheSameDelayCanBePickedAgain() async {
        recorder.failing = [500]
        let editor = editor(delay: 250)
        editor.edit(500)
        await editor.settle()
        recorder.failing = []

        editor.edit(500)
        await editor.settle()

        #expect(recorder.picks == [500, 500])
        #expect(editor.draft == 500)
    }

    // A draft that waits when the screen goes away

    @Test func aDraftThatStillWaitsIsPickedWhenTheScreenGoesAway() async {
        let editor = editor(delay: 250, pause: .seconds(60))
        editor.edit(500)

        await editor.pickWaitingDraft()

        #expect(recorder.picks == [500])

        await editor.pickWaitingDraft()
        await editor.settle()

        #expect(recorder.picks == [500])
    }

    @Test func nothingIsPickedWhenTheScreenGoesAwayAndNoDraftWaits() async {
        let editor = editor(delay: 250)

        await editor.pickWaitingDraft()

        #expect(recorder.picks.isEmpty)
    }

    @Test func aDraftThatWasPickedAfterThePauseIsNotPickedAgainWhenTheScreenGoesAway() async {
        let editor = editor(delay: 250)
        editor.edit(500)
        await editor.settle()

        await editor.pickWaitingDraft()

        #expect(recorder.picks == [500])
    }

    // The delay that a reading states

    @Test func theDraftTakesAnotherDelayThatAReadingStates() async {
        let editor = editor(delay: 250)

        editor.take(serviceDelay: 100)
        await editor.settle()

        #expect(editor.draft == 100)
        #expect(editor.text == "100")
        #expect(recorder.picks.isEmpty)
    }

    @Test func aDraftThatWaitsIsDroppedWhenAReadingStatesAnotherDelay() async {
        let editor = editor(delay: 250, pause: .seconds(60))
        editor.edit(500)

        editor.take(serviceDelay: 100)
        await editor.pickWaitingDraft()
        await editor.settle()

        #expect(editor.draft == 100)
        #expect(recorder.picks.isEmpty)
    }

    @Test func aReadingThatStatesTheSameDelayLeavesADraftThatWaits() async {
        let editor = editor(delay: 250)
        editor.edit(500)

        editor.take(serviceDelay: 250)

        #expect(editor.draft == 500)

        await editor.settle()

        #expect(recorder.picks == [500])
    }

    @Test func theReadingAfterAPickOfTheEditorLeavesTheNextDraftThatWaits() async {
        let editor = editor(delay: 250)
        editor.edit(500)
        await editor.settle()
        editor.edit(600)

        editor.take(serviceDelay: 500)

        #expect(editor.draft == 600)

        await editor.settle()

        #expect(recorder.picks == [500, 600])
    }

    // The field

    @Test func aDelayThatIsTypedDigitByDigitIsPickedOnce() async {
        let editor = editor(delay: 250)

        editor.text = "5"
        editor.text = "50"
        editor.text = "500"
        await editor.settle()

        #expect(editor.draft == 500)
        #expect(recorder.picks == [500])
    }

    @Test(arguments: [
        ("1a2", 12, "12"),
        ("007", 7, "7"),
        (" 40 ", 40, "40"),
        ("99999999999999999999999", 60_000, "60000"),
        ("60000", 60_000, "60000"),
        ("60001", 60_000, "60000"),
        ("٥٠٠", 500, "500"),
        ("５０ ms", 50, "50")
    ])
    func onlyTheDigitsOfATypedTextCount(typed: String, draft: Int, text: String) async {
        let editor = editor(delay: 250)

        editor.text = typed

        #expect(editor.draft == draft)

        await editor.settle()

        #expect(editor.text == text)
        #expect(recorder.picks == [draft])
    }

    /// A field reports its text to the editor while the person types. The editor leaves that text as it is,
    /// because SwiftUI does not draw a field again whose corrected text is the text of the state before.
    @Test func theFieldKeepsWhatThePersonTypedUntilThePauseIsOver() async {
        let editor = editor(delay: 250)

        editor.text = "7250"
        editor.text = "70250"
        editor.text = "700250"

        #expect(editor.text == "700250")
        #expect(editor.draft == 60_000)
        #expect(editor.prompt == "60000")

        await editor.settle()

        #expect(editor.text == "60000")
        #expect(recorder.picks == [60_000])
    }

    @Test func theFieldIsEmptyAndItsPromptShowsTheDraftWhenThePersonBeginsToType() async {
        let editor = editor(delay: 250)

        editor.beginTyping()

        #expect(editor.text.isEmpty)
        #expect(editor.prompt == "250")
        #expect(editor.draft == 250)

        editor.text = "500"
        await editor.settle()

        #expect(editor.text == "500")
        #expect(recorder.picks == [500])
    }

    @Test func aFieldThatThePersonLeavesWithoutTypingShowsTheDelayAgainAndPicksNothing() async {
        let editor = editor(delay: 250)

        editor.beginTyping()
        editor.endTyping()
        await editor.settle()

        #expect(editor.text == "250")
        #expect(recorder.picks.isEmpty)
    }

    @Test func aDraftThatWaitsIsStillPickedWhenThePersonBeginsToType() async {
        let editor = editor(delay: 250)
        editor.stepUp()

        editor.beginTyping()

        #expect(editor.prompt == "350")

        await editor.settle()

        #expect(editor.text.isEmpty)
        #expect(recorder.picks == [350])
    }

    @Test func aStepShowsTheDraftInAFieldThatIsEmpty() {
        let editor = editor(delay: 250)
        editor.beginTyping()

        editor.stepUp()

        #expect(editor.text == "350")
    }

    @Test func theFieldShowsTheDraftWhenThePersonLeavesIt() {
        let editor = editor(delay: 250, pause: .seconds(60))
        editor.text = "007"

        editor.endTyping()

        #expect(editor.text == "7")
        #expect(editor.draft == 7)
    }

    @Test func theFieldShowsTheDraftWhenTheScreenGoesAway() async {
        let editor = editor(delay: 250, pause: .seconds(60))
        editor.text = "70000"

        await editor.pickWaitingDraft()

        #expect(editor.text == "60000")
        #expect(recorder.picks == [60_000])
    }

    @Test func aFieldThatThePersonClearedPicksNothingAndShowsTheDelayAgainWhenThePersonLeavesIt() async {
        let editor = editor(delay: 250)
        editor.text = "5"

        editor.text = ""

        #expect(editor.text.isEmpty)
        #expect(editor.draft == 250)
        #expect(editor.prompt == "250")

        await editor.settle()

        #expect(recorder.picks.isEmpty)
        #expect(editor.text.isEmpty)

        editor.endTyping()

        #expect(editor.text == "250")
    }

    @Test(arguments: ["ms", " ", "½", "万"])
    func aTextWithoutADigitStatesNoDelayAndLeavesTheFieldAfterThePause(typed: String) async {
        let editor = editor(delay: 250)
        editor.text = "5"

        editor.text = typed

        #expect(editor.text == typed)
        #expect(editor.draft == 250)

        await editor.settle()

        #expect(recorder.picks.isEmpty)
        #expect(editor.text.isEmpty)
        #expect(editor.prompt == "250")
    }

    @Test func leavingAFieldThatHoldsADelayChangesNothing() {
        let editor = editor(delay: 250)
        editor.text = "500"

        editor.endTyping()

        #expect(editor.text == "500")
        #expect(editor.draft == 500)
    }

    // The range

    @Test func aDelayBelowTheRangeIsBroughtIntoTheRange() {
        let editor = editor(delay: 250)

        editor.edit(-5)

        #expect(editor.draft == 0)
        #expect(editor.canStepDown == false)
        #expect(editor.canStepUp)
    }

    @Test func aStepChangesTheDraftByOneHundredMillisecondsWithinTheRange() {
        let editor = editor(delay: 59_950)

        editor.stepUp()

        #expect(editor.draft == 60_000)
        #expect(editor.canStepUp == false)

        editor.stepDown()

        #expect(editor.draft == 59_900)
        #expect(DelayEditor.range == 0...60_000)
        #expect(DelayEditor.step == 100)
    }
}
#endif
