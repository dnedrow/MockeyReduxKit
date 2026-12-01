#if os(iOS)
import Observation

/// Edits the delay of a service on the Service settings screen: holds the draft that the field and the
/// stepper show, and picks the draft when the person has stopped changing it.
///
/// The draft is the delay of the service at first, and it takes the delay of the service again whenever a
/// reading states another one. A change by the person is brought into the range from 0 to 60,000 ms. After
/// each change, the editor waits for a pause. A further change starts the pause anew, so a value that the
/// person reaches in several steps is picked once. The editor picks nothing for the delay that the service
/// has already.
///
/// The field is empty when the person begins to type, and its prompt shows the draft. So the person types a
/// new delay, and never digits before or behind the ones of the delay that the field showed. While the person
/// types, the field shows what they typed, also where that is not the draft: a delay above the range, or a
/// text with other characters than digits. When the pause is over, the editor puts the draft into the field,
/// and it empties a field whose text has no digit. It never replaces the text of the field while the field
/// reports that text, because SwiftUI does not draw a field again whose corrected text is the text that the
/// editor held before.
///
/// The editor is no view, so that tests can drive it with a short pause.
@MainActor @Observable
final class DelayEditor {
    /// The delays in milliseconds that the person can set.
    static let range = 0...60_000

    /// By how many milliseconds one step of the stepper changes the delay.
    static let step = 100

    /// The delay in milliseconds that the screen shows, and that is picked after the pause.
    private(set) var draft: Int

    /// The text of the field: the draft, or what the person typed since the last pause.
    private(set) var fieldText: String

    @ObservationIgnored private var serviceDelay: Int
    @ObservationIgnored private let pause: Duration
    @ObservationIgnored private let pick: @MainActor (Int) async -> Bool

    /// The task that waits for the pause and picks the draft afterwards.
    @ObservationIgnored private var task: Task<Void, Never>?

    /// Whether the task still waits for the pause, so that the draft is not picked yet.
    @ObservationIgnored private var isWaiting = false

    /// Creates an editor for the delay of a service.
    ///
    /// - Parameters:
    ///   - delay: The delay of the service in milliseconds. It is shown as it is, also when it is not in the
    ///     range that the person can set.
    ///   - pause: How long the draft must stay the same before it is picked.
    ///   - pick: Picks a delay in milliseconds for the service, and returns whether the pick was made.
    init(delay: Int, pause: Duration = .milliseconds(400), pick: @escaping @MainActor (Int) async -> Bool) {
        draft = delay
        fieldText = String(delay)
        serviceDelay = delay
        self.pause = pause
        self.pick = pick
    }

    /// The text of the field. Setting it is a change by the person.
    var text: String {
        get { fieldText }
        set { type(newValue) }
    }

    /// What the field shows while it is empty: the draft, which is the delay of the service then.
    var prompt: String {
        String(draft)
    }

    /// Whether a step up changes the draft.
    var canStepUp: Bool {
        draft < Self.range.upperBound
    }

    /// Whether a step down changes the draft.
    var canStepDown: Bool {
        draft > Self.range.lowerBound
    }

    /// Takes a delay that the person set: brings it into the range, shows it, and picks it after the pause.
    func edit(_ delay: Int) {
        show(min(max(delay, Self.range.lowerBound), Self.range.upperBound))
        wait()
    }

    /// Takes the text that the person typed into the field.
    ///
    /// The draft is the delay that the digits of the text state, brought into the range. The digits of every
    /// script count, and everything else is left out. A text without a digit states no delay: the draft goes
    /// back to the delay of the service, so nothing is picked until the person types a digit or uses the
    /// stepper.
    ///
    /// The field keeps the text as the person typed it until the pause is over.
    func type(_ text: String) {
        fieldText = text
        let digits = text.compactMap(Self.digit)
        draft = digits.isEmpty ? serviceDelay : Self.delay(of: digits)
        wait()
    }

    /// Empties the field for a new delay. The draft stays as it is, and the prompt of the field shows it. The
    /// screen calls this when the field gets the focus.
    ///
    /// A tap puts the cursor before or behind the digits of a field, depending on where it lands. Digits that
    /// the person types before the old ones state another delay than the person means, so the field holds no
    /// old digits while the person types.
    func beginTyping() {
        if fieldText.isEmpty == false {
            fieldText = ""
        }
    }

    /// Shows the draft in the field, in the place of what the person typed. The screen calls this when the
    /// field loses the focus, and when the screen appears.
    func endTyping() {
        showDraft()
    }

    /// Raises the draft by one step.
    func stepUp() {
        edit(draft + Self.step)
    }

    /// Lowers the draft by one step.
    func stepDown() {
        edit(draft - Self.step)
    }

    /// Takes the delay that a reading of the store states for the service.
    ///
    /// The draft takes the delay when it is another one than the reading before stated, and a draft that
    /// waited is dropped. A reading that states the same delay changes nothing, so it does not interrupt the
    /// person.
    func take(serviceDelay delay: Int) {
        guard delay != serviceDelay else {
            return
        }
        serviceDelay = delay
        task?.cancel()
        isWaiting = false
        show(delay)
    }

    /// Picks a draft that still waits for the pause, without waiting any longer. The screen calls this when
    /// it goes away.
    func pickWaitingDraft() async {
        guard isWaiting else {
            return
        }
        task?.cancel()
        isWaiting = false
        showDraft()
        await pickDraft()
    }

    /// Waits until no draft waits and no pick is under way. The tests wait with it.
    func settle() async {
        while let current = task {
            await current.value
            if task == current {
                task = nil
            }
        }
    }

    private func show(_ delay: Int) {
        draft = delay
        showDraft()
    }

    /// Puts the draft into the field, unless the field shows it already.
    private func showDraft() {
        let text = String(draft)
        if fieldText != text {
            fieldText = text
        }
    }

    /// Puts into the field what counts of its text, when the pause is over: the draft, or nothing for a text
    /// without a digit. A field that the person cleared stays empty, because they are about to type.
    private func showTypedDelay() {
        if fieldText.contains(where: { Self.digit($0) != nil }) {
            showDraft()
        } else if fieldText.isEmpty == false {
            fieldText = ""
        }
    }

    /// The value of a character that is a decimal digit of any script, such as `7` or `٧`.
    private static func digit(_ character: Character) -> Int? {
        guard character.unicodeScalars.count == 1, character.unicodeScalars.first?.properties.numericType == .decimal else {
            return nil
        }
        return character.wholeNumberValue
    }

    /// The delay that the digits state. It is the upper bound of the range for every delay above the range,
    /// however many digits there are.
    private static func delay(of digits: [Int]) -> Int {
        digits.reduce(0) { delay, digit in
            min(delay * 10 + digit, range.upperBound)
        }
    }

    /// Starts the pause anew. A task that still waits is canceled, and a pick that is under way finishes.
    private func wait() {
        task?.cancel()
        isWaiting = true
        task = Task { [weak self, pause] in
            do {
                try await Task.sleep(for: pause)
            } catch {
                return
            }
            guard let self, Task.isCancelled == false else {
                return
            }
            isWaiting = false
            showTypedDelay()
            await pickDraft()
        }
    }

    /// Picks the draft, unless it is the delay that the service has. A pick that fails puts the draft back to
    /// the delay of the service, unless the person changed the draft in the meantime.
    private func pickDraft() async {
        let delay = draft
        guard delay != serviceDelay else {
            return
        }
        if await pick(delay) {
            serviceDelay = delay
        } else if draft == delay {
            show(serviceDelay)
        }
    }
}
#endif
