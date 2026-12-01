// MockeyReduxUI is meant for the SwiftUI screens that an app can show to work with the definitions that
// MockeyReduxLib holds. The module has no screens yet: this file only gives the target a source file.
//
// Every source file of the module is wrapped in `#if os(iOS)`. iOS is the platform of the package, and a Mac,
// which only builds the package and runs its tests, compiles the module without declarations.

#if os(iOS)
import MockeyReduxLib
#endif
