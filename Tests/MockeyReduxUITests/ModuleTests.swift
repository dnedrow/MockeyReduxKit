#if os(iOS)
@testable import MockeyReduxUI
import Testing

/// The first test of the screens: the module can be imported as testable. The sources of the module and of
/// its tests are compiled for iOS only, so the tests of this target run on an iOS Simulator and not on a Mac.
struct ModuleTests {
    @Test func theModuleCanBeImportedAsTestable() {}
}
#endif
