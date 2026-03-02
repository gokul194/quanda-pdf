import PDFKit
import SwiftUI

class AnnotationViewModel: ObservableObject {
    @Published var currentTool: AnnotationTool = .none
    @Published var highlightColor: HighlightColor = .yellow
    @Published var textFontSize: CGFloat = 14
    @Published var freehandColor: NSColor = .red
    @Published var freehandLineWidth: CGFloat = 2.0

    weak var pdfView: PDFView?

    func addHighlight(for selection: PDFSelection?) {
        guard let selection = selection else { return }

        let lines = selection.selectionsByLine()
        for line in lines {
            guard let page = line.pages.first else { continue }
            let bounds = line.bounds(for: page)

            let annotation = PDFAnnotation(bounds: bounds, forType: .highlight, withProperties: nil)
            annotation.color = highlightColor.color
            page.addAnnotation(annotation)
        }
    }

    func addTextNote(at point: CGPoint, on page: PDFPage, text: String = "Note") {
        let bounds = CGRect(x: point.x - 10, y: point.y - 10, width: 20, height: 20)
        let annotation = PDFAnnotation(bounds: bounds, forType: .text, withProperties: nil)
        annotation.contents = text
        annotation.color = .systemYellow
        page.addAnnotation(annotation)
    }

    func addFreeTextAnnotation(at point: CGPoint, on page: PDFPage, text: String) {
        let size = CGSize(width: 200, height: 40)
        let bounds = CGRect(
            x: point.x,
            y: point.y - size.height,
            width: size.width,
            height: size.height
        )

        let annotation = PDFAnnotation(bounds: bounds, forType: .freeText, withProperties: nil)
        annotation.contents = text
        annotation.font = NSFont.systemFont(ofSize: textFontSize)
        annotation.fontColor = .labelColor
        annotation.color = .clear
        page.addAnnotation(annotation)
    }

    func addInkAnnotation(path: NSBezierPath, on page: PDFPage) {
        let annotation = PDFAnnotation(bounds: page.bounds(for: .mediaBox), forType: .ink, withProperties: nil)
        annotation.add(path)
        annotation.color = freehandColor
        annotation.border = PDFBorder()
        annotation.border?.lineWidth = freehandLineWidth
        page.addAnnotation(annotation)
    }

    func removeAnnotation(_ annotation: PDFAnnotation, from page: PDFPage) {
        page.removeAnnotation(annotation)
    }

    // MARK: - Underline & Strikethrough

    func addUnderline(for selection: PDFSelection?) {
        guard let selection = selection else { return }
        let lines = selection.selectionsByLine()
        for line in lines {
            guard let page = line.pages.first else { continue }
            let bounds = line.bounds(for: page)
            let annotation = PDFAnnotation(bounds: bounds, forType: .underline, withProperties: nil)
            annotation.color = highlightColor.color.withAlphaComponent(1.0)
            page.addAnnotation(annotation)
        }
    }

    func addStrikethrough(for selection: PDFSelection?) {
        guard let selection = selection else { return }
        let lines = selection.selectionsByLine()
        for line in lines {
            guard let page = line.pages.first else { continue }
            let bounds = line.bounds(for: page)
            let annotation = PDFAnnotation(bounds: bounds, forType: .strikeOut, withProperties: nil)
            annotation.color = .systemRed
            page.addAnnotation(annotation)
        }
    }

    // MARK: - Shape Annotations

    @Published var shapeColor: NSColor = .systemBlue
    @Published var shapeLineWidth: CGFloat = 2.0

    func addRectangle(at point: CGPoint, on page: PDFPage, size: CGSize = CGSize(width: 150, height: 100)) {
        let bounds = CGRect(x: point.x, y: point.y - size.height, width: size.width, height: size.height)
        let annotation = PDFAnnotation(bounds: bounds, forType: .square, withProperties: nil)
        annotation.color = shapeColor
        annotation.border = PDFBorder()
        annotation.border?.lineWidth = shapeLineWidth
        annotation.interiorColor = .clear
        page.addAnnotation(annotation)
    }

    func addOval(at point: CGPoint, on page: PDFPage, size: CGSize = CGSize(width: 150, height: 100)) {
        let bounds = CGRect(x: point.x, y: point.y - size.height, width: size.width, height: size.height)
        let annotation = PDFAnnotation(bounds: bounds, forType: .circle, withProperties: nil)
        annotation.color = shapeColor
        annotation.border = PDFBorder()
        annotation.border?.lineWidth = shapeLineWidth
        annotation.interiorColor = .clear
        page.addAnnotation(annotation)
    }

    func addLine(from start: CGPoint, to end: CGPoint, on page: PDFPage) {
        let minX = min(start.x, end.x)
        let minY = min(start.y, end.y)
        let maxX = max(start.x, end.x)
        let maxY = max(start.y, end.y)
        let bounds = CGRect(x: minX, y: minY, width: max(maxX - minX, 1), height: max(maxY - minY, 1))

        let annotation = PDFAnnotation(bounds: bounds, forType: .line, withProperties: nil)
        annotation.startPoint = start
        annotation.endPoint = end
        annotation.color = shapeColor
        annotation.border = PDFBorder()
        annotation.border?.lineWidth = shapeLineWidth
        page.addAnnotation(annotation)
    }

    func addArrow(from start: CGPoint, to end: CGPoint, on page: PDFPage) {
        let minX = min(start.x, end.x)
        let minY = min(start.y, end.y)
        let maxX = max(start.x, end.x)
        let maxY = max(start.y, end.y)
        let bounds = CGRect(x: minX, y: minY, width: max(maxX - minX, 1), height: max(maxY - minY, 1))

        let annotation = PDFAnnotation(bounds: bounds, forType: .line, withProperties: nil)
        annotation.startPoint = start
        annotation.endPoint = end
        annotation.color = shapeColor
        annotation.border = PDFBorder()
        annotation.border?.lineWidth = shapeLineWidth
        annotation.endLineStyle = .openArrow
        page.addAnnotation(annotation)
    }

    // MARK: - Signature Annotation

    func addSignatureAnnotation(image: NSImage, on page: PDFPage, at point: CGPoint, size: CGSize) {
        let bounds = CGRect(
            x: point.x - size.width / 2,
            y: point.y - size.height / 2,
            width: size.width,
            height: size.height
        )
        let annotation = ImageStampAnnotation(bounds: bounds, image: image)
        page.addAnnotation(annotation)
    }
}
