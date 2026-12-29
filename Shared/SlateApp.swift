import SwiftUI

@main
struct SlateApp: App {
    var body: some Scene {
        WindowGroup {
            #if os(macOS)
            MacWorkspace()
            #else
            PhoneWorkspace()
            #endif
        }
        #if os(macOS)
        .defaultSize(width: 1024, height: 720)
        #endif
    }
}
