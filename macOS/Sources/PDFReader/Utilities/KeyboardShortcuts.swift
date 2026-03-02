import SwiftUI

// Centralized keyboard shortcut definitions
extension KeyboardShortcut {
    static let openFile = KeyboardShortcut("o", modifiers: .command)
    static let search = KeyboardShortcut("f", modifiers: .command)
    static let zoomIn = KeyboardShortcut("+", modifiers: .command)
    static let zoomOut = KeyboardShortcut("-", modifiers: .command)
    static let zoomToFit = KeyboardShortcut("0", modifiers: .command)
    static let nextPage = KeyboardShortcut(.downArrow, modifiers: .command)
    static let previousPage = KeyboardShortcut(.upArrow, modifiers: .command)
    static let firstPage = KeyboardShortcut(.home, modifiers: .command)
    static let lastPage = KeyboardShortcut(.end, modifiers: .command)
    static let toggleSidebar = KeyboardShortcut("s", modifiers: [.command, .control])
    static let addBookmark = KeyboardShortcut("d", modifiers: .command)
    static let exportDocument = KeyboardShortcut("e", modifiers: [.command, .shift])
    static let ocrCurrentPage = KeyboardShortcut("r", modifiers: [.command, .shift])
    static let newDocument = KeyboardShortcut("n", modifiers: .command)
    static let signDocument = KeyboardShortcut("g", modifiers: [.command, .shift])
    static let pageManagement = KeyboardShortcut("p", modifiers: [.command, .shift])
}
