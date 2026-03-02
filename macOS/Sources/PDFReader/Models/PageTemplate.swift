import Foundation
import CoreGraphics

enum PageSize: String, CaseIterable, Identifiable {
    case a4
    case letter
    case legal
    case custom

    var id: String { rawValue }

    var dimensions: CGSize {
        switch self {
        case .a4: CGSize(width: 595.28, height: 841.89)
        case .letter: CGSize(width: 612, height: 792)
        case .legal: CGSize(width: 612, height: 1008)
        case .custom: CGSize(width: 612, height: 792)
        }
    }

    var label: String {
        switch self {
        case .a4: "A4"
        case .letter: "US Letter"
        case .legal: "US Legal"
        case .custom: "Custom"
        }
    }
}

enum PageTemplate: String, CaseIterable, Identifiable {
    case blank
    case lined
    case grid
    case dotGrid

    var id: String { rawValue }

    var label: String {
        switch self {
        case .blank: "Blank"
        case .lined: "Lined"
        case .grid: "Grid"
        case .dotGrid: "Dot Grid"
        }
    }

    var systemImage: String {
        switch self {
        case .blank: "doc"
        case .lined: "line.3.horizontal"
        case .grid: "grid"
        case .dotGrid: "circle.grid.3x3"
        }
    }
}

struct TextBlock: Identifiable {
    let id: UUID
    var text: String
    var position: CGPoint
    var size: CGSize
    var fontSize: CGFloat
    var fontName: String

    init(text: String, position: CGPoint, size: CGSize = CGSize(width: 500, height: 100), fontSize: CGFloat = 14, fontName: String = "Helvetica") {
        self.id = UUID()
        self.text = text
        self.position = position
        self.size = size
        self.fontSize = fontSize
        self.fontName = fontName
    }
}

struct ImageBlock: Identifiable {
    let id: UUID
    var imageData: Data
    var position: CGPoint
    var size: CGSize

    init(imageData: Data, position: CGPoint, size: CGSize) {
        self.id = UUID()
        self.imageData = imageData
        self.position = position
        self.size = size
    }
}

struct PDFPageContent: Identifiable {
    let id: UUID
    var template: PageTemplate
    var pageSize: PageSize
    var customWidth: CGFloat?
    var customHeight: CGFloat?
    var textBlocks: [TextBlock]
    var imageBlocks: [ImageBlock]

    var effectiveSize: CGSize {
        if pageSize == .custom {
            return CGSize(
                width: customWidth ?? 612,
                height: customHeight ?? 792
            )
        }
        return pageSize.dimensions
    }

    init(template: PageTemplate = .blank, pageSize: PageSize = .a4) {
        self.id = UUID()
        self.template = template
        self.pageSize = pageSize
        self.textBlocks = []
        self.imageBlocks = []
    }
}
