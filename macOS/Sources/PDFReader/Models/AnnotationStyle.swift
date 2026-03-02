import SwiftUI

enum AnnotationTool: String, CaseIterable, Identifiable {
    case none
    case highlight
    case underline
    case strikethrough
    case note
    case freehand
    case text
    case rectangle
    case oval
    case line
    case arrow
    case signature

    var id: String { rawValue }

    var label: String {
        switch self {
        case .none: "Select"
        case .highlight: "Highlight"
        case .underline: "Underline"
        case .strikethrough: "Strikethrough"
        case .note: "Note"
        case .freehand: "Draw"
        case .text: "Text"
        case .rectangle: "Rectangle"
        case .oval: "Oval"
        case .line: "Line"
        case .arrow: "Arrow"
        case .signature: "Signature"
        }
    }

    var systemImage: String {
        switch self {
        case .none: "cursor.rays"
        case .highlight: "highlighter"
        case .underline: "underline"
        case .strikethrough: "strikethrough"
        case .note: "note.text"
        case .freehand: "pencil.tip"
        case .text: "character.textbox"
        case .rectangle: "rectangle"
        case .oval: "oval"
        case .line: "line.diagonal"
        case .arrow: "arrow.right"
        case .signature: "signature"
        }
    }
}

enum HighlightColor: String, CaseIterable, Identifiable {
    case yellow
    case green
    case blue
    case pink
    case orange

    var id: String { rawValue }

    var color: NSColor {
        switch self {
        case .yellow: .systemYellow.withAlphaComponent(0.3)
        case .green: .systemGreen.withAlphaComponent(0.3)
        case .blue: .systemBlue.withAlphaComponent(0.3)
        case .pink: .systemPink.withAlphaComponent(0.3)
        case .orange: .systemOrange.withAlphaComponent(0.3)
        }
    }

    var swiftUIColor: Color {
        switch self {
        case .yellow: .yellow
        case .green: .green
        case .blue: .blue
        case .pink: .pink
        case .orange: .orange
        }
    }
}
