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
/// The editor is no view, so that tests can drive it with a short pause.
@MainActor @Observable
final class DelayEditor {
    /// The delays in milliseconds that the person can set.
    static let range = 0...60_000

    /// By how many milliseconds one step of the stepper changes the delay.
    static let step = 100

    /// The delay in milliseconds that the screen shows, and that is picked after the pause.
    private(set) var draft: Int

    /// The digits of the field, which are empty while the person has cleared the field.
    private(set) var digits: String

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
        digits = String(delay)
        serviceDelay = delay
        self.pause = pause
        self.pick = pick
    }

    /// The text of the field. Setting it is a change by the person.
    var text: String {
        get { digits }
        set { type(newValue) }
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
    /// Everything but the digits is left out. A text without a digit is no delay: the draft goes back to the
    /// delay of the service, and nothing is picked until the person types a digit or uses the stepper.
    func type(_ text: String) {
        let typed = text.filter { ("0"..."9").contains($0) }
        guard typed.isEmpty == false else {
            task?.cancel()
            isWaiting = false
            draft = serviceDelay
            digits = ""
            return
        }
        // Digits that are too many for an integer state a delay above the range.
        edit(Int(typed) ?? Self.range.upperBound)
    }

    /// Shows the draft in the field again, when the person left a field that they had cleared. The screen
    /// calls this when the field loses the focus, and when the screen appears.
    func endTyping() {
        if digits.isEmpty {
            digits = String(draft)
        }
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
        digits = String(delay)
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
