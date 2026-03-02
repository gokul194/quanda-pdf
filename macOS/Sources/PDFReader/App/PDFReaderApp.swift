import SwiftUI

@main
struct PDFReaderApp: App {
    var body: some Scene {
        WindowGroup {
            ContentView()
        }
        .commands {
            AppCommands()
        }
        .defaultSize(width: 1000, height: 700)
    }
}
