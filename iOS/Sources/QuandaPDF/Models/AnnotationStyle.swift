import SwiftUI
import PDFKit

enum AnnotationTool: String, CaseIterable, Identifiable {
    case none = "None"
    case highlight = "Highlight"
    case underline = "Underline"
    case strikethrough = "Strikethrough"
    case note = "Note"
    case freehand = "Freehand"
    case text = "Text"
    case rectangle = "Rectangle"
    case oval = "Oval"
    case line = "Line"
    case arrow = "Arrow"
    case signature = "Signature"
    case eraser = "Eraser"

    var id: String { rawValue }

    var systemImage: String {
        switch self {
        case .none: return "hand.point.up"
        case .highlight: return "highlighter"
        case .underline: return "underline"
        case .strikethrough: return "strikethrough"
        case .note: return "note.text"
        case .freehand: return "pencil.tip"
        case .text: return "textformat"
        case .rectangle: return "rectangle"
        case .oval: return "oval"
        case .line: return "line.diagonal"
        case .arrow: return "arrow.right"
        case .signature: return "signature"
        case .eraser: return "eraser"
        }
    }

    var pdfAnnotationSubtype: PDFAnnotationSubtype? {
        switch self {
        case .highlight: return .highlight
        case .underline: return .underline
        case .strikethrough: return .strikeOut
        case .note: return .text
        case .freehand: return .ink
        case .text: return .freeText
        case .rectangle: return .square
        case .oval: return .circle
        case .line: return .line
        case .arrow: return .line
        default: return nil
        }
    }
}

struct AnnotationStyle {
    var tool: AnnotationTool = .none
    var color: Color = .yellow
    var opacity: Double = 0.5
    var lineWidth: CGFloat = 2.0
    var fontSize: CGFloat = 14.0
    var fontName: String = "Helvetica"

    var uiColor: UIColor {
        UIColor(color).withAlphaComponent(CGFloat(opacity))
    }

    var opaqueUIColor: UIColor {
        UIColor(color)
    }

    static let defaultHighlight = AnnotationStyle(tool: .highlight, color: .yellow, opacity: 0.5)
    static let defaultUnderline = AnnotationStyle(tool: .underline, color: .red, opacity: 1.0, lineWidth: 1.0)
    static let defaultStrikethrough = AnnotationStyle(tool: .strikethrough, color: .red, opacity: 1.0, lineWidth: 1.0)
    static let defaultNote = AnnotationStyle(tool: .note, color: .yellow, opacity: 1.0)
    static let defaultFreehand = AnnotationStyle(tool: .freehand, color: .blue, opacity: 1.0, lineWidth: 2.0)
    static let defaultText = AnnotationStyle(tool: .text, color: .black, opacity: 1.0, fontSize: 14.0)
    static let defaultRectangle = AnnotationStyle(tool: .rectangle, color: .blue, opacity: 0.3, lineWidth: 2.0)
    static let defaultOval = AnnotationStyle(tool: .oval, color: .blue, opacity: 0.3, lineWidth: 2.0)
    static let defaultLine = AnnotationStyle(tool: .line, color: .red, opacity: 1.0, lineWidth: 2.0)
    static let defaultArrow = AnnotationStyle(tool: .arrow, color: .red, opacity: 1.0, lineWidth: 2.0)

    static func defaultStyle(for tool: AnnotationTool) -> AnnotationStyle {
        switch tool {
        case .none: return AnnotationStyle()
        case .highlight: return defaultHighlight
        case .underline: return defaultUnderline
        case .strikethrough: return defaultStrikethrough
        case .note: return defaultNote
        case .freehand: return defaultFreehand
        case .text: return defaultText
        case .rectangle: return defaultRectangle
        case .oval: return defaultOval
        case .line: return defaultLine
        case .arrow: return defaultArrow
        case .signature: return AnnotationStyle(tool: .signature, color: .black, opacity: 1.0, lineWidth: 2.0)
        case .eraser: return AnnotationStyle(tool: .eraser)
        }
    }
}

struct AnnotationColorOption: Identifiable {
    let id = UUID()
    let name: String
    let color: Color

    static let allOptions: [AnnotationColorOption] = [
        AnnotationColorOption(name: "Red", color: .red),
        AnnotationColorOption(name: "Orange", color: .orange),
        AnnotationColorOption(name: "Yellow", color: .yellow),
        AnnotationColorOption(name: "Green", color: .green),
        AnnotationColorOption(name: "Blue", color: .blue),
        AnnotationColorOption(name: "Purple", color: .purple),
        AnnotationColorOption(name: "Pink", color: .pink),
        AnnotationColorOption(name: "Black", color: .black),
        AnnotationColorOption(name: "Gray", color: .gray),
        AnnotationColorOption(name: "White", color: .white),
    ]
}
