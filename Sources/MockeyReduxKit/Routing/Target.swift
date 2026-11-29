/// What a request asks for: the URL of the request as it is written, without its query string and without a
/// fragment, after the enabled twist configuration rewrote it.
///
/// A target that begins with `http://` or `https://`, in any letter case, is absolute: it is the URL of a real
/// service. A service is looked up for an absolute target only.
struct Target {
    /// The text of the target. A request is forwarded to this text, never to its normalized form.
    let text: String

    /// Whether the target is the URL of a real service.
    let isAbsolute: Bool

    /// The target in the form in which it is compared with URL patterns, see ``URLText/normalized(_:)``.
    let normalized: String

    /// What the normalized form holds between its slashes. A URL pattern matches the target one such part at
    /// a time.
    let segments: [[Unicode.Scalar]]

    /// Creates the target with the given text.
    init(_ text: String) {
        self.text = text
        isAbsolute = URLText.scheme(of: text) != nil
        normalized = URLText.normalized(text)
        segments = normalized.unicodeScalars.split(separator: "/", omittingEmptySubsequences: false).map { Array($0) }
    }
}
