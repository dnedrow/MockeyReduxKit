import Foundation

/// The URL of a request, taken apart as it is written.
struct RequestAddress: Hashable {
    /// The URL without its query string and without a fragment. It is the target of the request before
    /// twisting, and the text that a `url` rule evaluates.
    let text: String

    /// The query string as it is written, without its `?`, or `nil` for a URL without one.
    let query: String?

    /// Takes the URL apart. What follows the first `#` is a fragment, which no part holds, and what follows
    /// the first `?` before it is the query string.
    init(_ url: URL) {
        let withoutFragment = url.absoluteString.divided(atFirst: "#").before
        (text, query) = withoutFragment.divided(atFirst: "?")
    }
}

/// One parameter of a request: a name and a value of its query string or of its URL-encoded form, both
/// decoded.
struct Parameter: Hashable {
    /// The name of the parameter.
    let name: String

    /// The value of the parameter, which is empty for a parameter without `=`.
    let value: String

    /// Returns the parameters that a query string or the text of a URL-encoded form holds, in its order.
    ///
    /// Parameters are separated by `&`, and the first `=` of a parameter separates its name from its value.
    /// Nothing between two `&` is no parameter. Names and values are decoded as form data is.
    static func parameters(of text: String) -> [Parameter] {
        text.parts(separatedBy: "&").filter { $0.isEmpty == false }.map { parameter in
            let (name, value) = parameter.divided(atFirst: "=")
            return Parameter(name: name.formDecoded, value: (value ?? "").formDecoded)
        }
    }
}

/// What scenarios and rules evaluate of a request, read once for all of them.
struct RequestContent {
    /// The HTTP method.
    let method: String

    /// The URL as it is written, without its query string and without a fragment.
    let url: String

    /// The query string as it is written, without its `?`, or `nil` for a request without one.
    let query: String?

    /// Every header of the request, in its order.
    let headers: [Header]

    /// The parameters of the query string, and after them the fields of the body when the `Content-Type`
    /// says that the body is a URL-encoded form.
    let parameters: [Parameter]

    /// The body as text when there is something in it to evaluate, and `nil` for a request without a body
    /// and for a body that holds nothing but whitespace.
    let bodyText: String?

    /// Reads the request, whose URL the address is.
    init(_ request: MockRequest, address: RequestAddress) {
        let contentType = request.headers.first { $0.name.equalsIgnoringCase("Content-Type") }?.value
        let body = Self.text(of: request.body, contentType: contentType)
        let isForm = ContentType.mediaType(of: contentType) == ContentType.form
        method = request.method
        url = address.text
        query = address.query
        headers = request.headers
        parameters = Parameter.parameters(of: address.query ?? "") + (isForm ? Parameter.parameters(of: body) : [])
        bodyText = body.isSpaceAndControlOnly ? nil : body
    }

    /// Reads the request.
    init(_ request: MockRequest) {
        self.init(request, address: RequestAddress(request.url))
    }

    /// Returns the body as text: in the charset that the `Content-Type` declares, and as UTF-8 when it
    /// declares none, one that is not known, or one in which the body is no text. Bytes that are no UTF-8
    /// become the replacement character.
    private static func text(of body: Data, contentType: String?) -> String {
        if let encoding = ContentType.encoding(of: contentType), encoding != .utf8,
           let text = String(data: body, encoding: encoding) {
            return text
        }
        return String(lossyUTF8: body)
    }
}
