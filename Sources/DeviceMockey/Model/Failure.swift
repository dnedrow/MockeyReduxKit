#if os(iOS)
/// A pick, a plan, or a reset of the screens that failed: what was tried, and the explanation of the error.
///
/// The view shows a failure in an alert. The screens show what the store holds after it, and not what the
/// person chose.
struct Failure: Hashable, Sendable {
    /// What was tried, as the title of the alert.
    let title: String

    /// The explanation of the error, as the engine states it.
    let message: String
}
#endif
