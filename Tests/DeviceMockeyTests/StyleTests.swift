#if os(iOS)
@testable import DeviceMockey
import DeviceMockeyLib
import SwiftUI
import Testing
import UIKit

/// The style of the screens, for the requirements "The look is defined in one place" and "Color is never the
/// only sign" of the specification `screen-style`.
///
/// The tests name roles and no values, so they hold when a color or a symbol of the style changes. The first
/// values of the roles are the ones of `Style.standard`.
struct StyleTests {
    private let style = Style.standard

    // The symbols

    @Test(arguments: Style.standard.symbols.all)
    func aSymbolOfTheStyleIsASymbolOfTheSystem(name: String) {
        #expect(UIImage(systemName: name) != nil, "The system has no symbol with the name \(name).")
    }

    @Test func theListOfTheSymbolsHoldsEverySymbolOfTheStyle() {
        let stored = Mirror(reflecting: style.symbols).children.compactMap { $0.value as? String }

        #expect(stored.isEmpty == false)
        #expect(style.symbols.all.sorted() == stored.sorted())
    }

    // The response modes

    @Test func eachResponseModeHasAColorOfItsOwn() {
        let colors = ResponseMode.allCases.map { style.colors.responseMode($0) }

        #expect(Set(colors).count == ResponseMode.allCases.count)
    }

    @Test func eachResponseModeHasASymbolOfItsOwn() {
        let symbols = ResponseMode.allCases.map { style.symbols.responseMode($0) }

        #expect(Set(symbols).count == ResponseMode.allCases.count)
    }

    // The status codes

    @Test func aStatusCodeHasTheColorOfItsRange() {
        #expect(style.colors.statusCode(100) == style.colors.otherStatus)
        #expect(style.colors.statusCode(200) == style.colors.successStatus)
        #expect(style.colors.statusCode(301) == style.colors.redirectStatus)
        #expect(style.colors.statusCode(404) == style.colors.clientErrorStatus)
        #expect(style.colors.statusCode(500) == style.colors.serverErrorStatus)
    }

    @Test func theRangesOfTheStatusCodesMeetWithoutAGap() {
        #expect(style.colors.statusCode(199) == style.colors.otherStatus)
        #expect(style.colors.statusCode(299) == style.colors.successStatus)
        #expect(style.colors.statusCode(300) == style.colors.redirectStatus)
        #expect(style.colors.statusCode(399) == style.colors.redirectStatus)
        #expect(style.colors.statusCode(400) == style.colors.clientErrorStatus)
        #expect(style.colors.statusCode(499) == style.colors.clientErrorStatus)
        #expect(style.colors.statusCode(599) == style.colors.serverErrorStatus)
        #expect(style.colors.statusCode(600) == style.colors.otherStatus)
    }

    @Test func theRangesOfTheStatusCodesHaveColorsOfTheirOwn() {
        let colors = [
            style.colors.otherStatus, style.colors.successStatus, style.colors.redirectStatus,
            style.colors.clientErrorStatus, style.colors.serverErrorStatus
        ]

        #expect(Set(colors).count == colors.count)
    }

    // The environment

    @Test func theDefaultOfTheEnvironmentEntryIsTheStandardStyle() {
        #expect(EnvironmentValues().style == Style.standard)
    }

    @Test func aStyleThatIsPutIntoTheEnvironmentIsRead() {
        var other = Style.standard
        other.spacing.groups += 1
        var environment = EnvironmentValues()

        environment.style = other

        #expect(environment.style == other)
        #expect(environment.style != Style.standard)
    }
}
#endif
