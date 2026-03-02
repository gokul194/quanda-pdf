import SwiftUI
import PDFKit
import Combine

@MainActor
class AnnotationViewModel: ObservableObject {
    @Published var currentTool: AnnotationTool = .none
    @Published var annotationStyle: AnnotationStyle = AnnotationStyle()
    @Published var isAnnotating: Bool = false
    @Published var showColorPicker: Bool = false
    @Published var showStyleOptions: Bool = false
    @Published var noteText: String = ""
    @Published var showNoteEditor: Bool = false
    @Published var freehandPoints: [CGPoint] = []
    @Published var currentFreehandPaths: [[CGPoint]] = []
    @Published var undoStack: [PDFAnnotation] = []

    private var currentNoteAnnotation: PDFAnnotation?
    private weak var activePDFView: PDFView?
    private var drawingStartPoint: CGPoint?
    private var shapeAnnotation: PDFAnnotation?

    func selectTool(_ tool: AnnotationTool) {
        currentTool = tool
        isAnnotating = tool != .none
        annotationStyle = AnnotationStyle.defaultStyle(for: tool)

        if tool == .none {
            freehandPoints = []
            currentFreehandPaths = []
        }
    }

    func setColor(_ color: Color) {
        annotationStyle.color = color
    }

    func setOpacity(_ opacity: Double) {
        annotationStyle.opacity = opacity
    }

    func setLineWidth(_ width: CGFloat) {
        annotationStyle.lineWidth = width
    }

    func setFontSize(_ size: CGFloat) {
        annotationStyle.fontSize = size
    }

    func setPDFView(_ view: PDFView) {
        activePDFView = view
    }

    // MARK: - Text Markup Annotations

    func addMarkupAnnotation(to pdfView: PDFView) {
        guard let currentSelection = pdfView.currentSelection else { return }

        let selectionsByPage = currentSelection.selectionsByLine()

        for selection in selectionsByPage {
            guard let page = selection.pages.first else { continue }
            let bounds = selection.bounds(for: page)

            guard bounds.width > 0, bounds.height > 0 else { continue }

            let annotation: PDFAnnotation

            switch currentTool {
            case .highlight:
                annotation = PDFAnnotation(bounds: bounds, forType: .highlight, withProperties: nil)
                annotation.color = annotationStyle.uiColor

            case .underline:
                annotation = PDFAnnotation(bounds: bounds, forType: .underline, withProperties: nil)
                annotation.color = annotationStyle.opaqueUIColor

            case .strikethrough:
                annotation = PDFAnnotation(bounds: bounds, forType: .strikeOut, withProperties: nil)
                annotation.color = annotationStyle.opaqueUIColor

            default:
                continue
            }

            page.addAnnotation(annotation)
            undoStack.append(annotation)
        }

        pdfView.clearSelection()
    }

    // MARK: - Note Annotations

    func addNoteAnnotation(at point: CGPoint, on page: PDFPage) {
        let bounds = CGRect(x: point.x - 12, y: point.y - 12, width: 24, height: 24)
        let annotation = PDFAnnotation(bounds: bounds, forType: .text, withProperties: nil)
        annotation.color = annotationStyle.opaqueUIColor
        annotation.contents = ""
        currentNoteAnnotation = annotation
        page.addAnnotation(annotation)
        undoStack.append(annotation)
        showNoteEditor = true
    }

    func saveNoteText() {
        currentNoteAnnotation?.contents = noteText
        noteText = ""
        showNoteEditor = false
        currentNoteAnnotation = nil
    }

    // MARK: - Freehand Drawing

    func startFreehandPath(at point: CGPoint) {
        freehandPoints = [point]
    }

    func continueFreehandPath(to point: CGPoint) {
        freehandPoints.append(point)
    }

    func endFreehandPath(on page: PDFPage, in pdfView: PDFView) {
        guard freehandPoints.count > 1 else {
            freehandPoints = []
            return
        }

        let convertedPoints = freehandPoints.map { point -> CGPoint in
            pdfView.convert(point, to: page)
        }

        let path = UIBezierPath()
        path.move(to: convertedPoints[0])
        for i in 1..<convertedPoints.count {
            path.addLine(to: convertedPoints[i])
        }

        let bounds = path.bounds.insetBy(dx: -annotationStyle.lineWidth * 2, dy: -annotationStyle.lineWidth * 2)
        let annotation = PDFAnnotation(bounds: bounds, forType: .ink, withProperties: nil)
        annotation.color = annotationStyle.opaqueUIColor

        let bezierPath = UIBezierPath()
        bezierPath.move(to: convertedPoints[0])
        for i in 1..<convertedPoints.count {
            bezierPath.addLine(to: convertedPoints[i])
        }

        annotation.add(bezierPath)
        annotation.border = PDFBorder()
        annotation.border?.lineWidth = annotationStyle.lineWidth

        page.addAnnotation(annotation)
        undoStack.append(annotation)

        currentFreehandPaths.append(freehandPoints)
        freehandPoints = []
    }

    // MARK: - Text Annotation

    func addTextAnnotation(at point: CGPoint, on page: PDFPage, in pdfView: PDFView) {
        let convertedPoint = pdfView.convert(point, to: page)
        let bounds = CGRect(x: convertedPoint.x, y: convertedPoint.y - 20, width: 200, height: 30)

        let annotation = PDFAnnotation(bounds: bounds, forType: .freeText, withProperties: nil)
        annotation.font = UIFont(name: annotationStyle.fontName, size: annotationStyle.fontSize)
            ?? UIFont.systemFont(ofSize: annotationStyle.fontSize)
        annotation.fontColor = annotationStyle.opaqueUIColor
        annotation.color = .clear
        annotation.contents = "Text"
        annotation.alignment = .left

        let border = PDFBorder()
        border.lineWidth = 0
        annotation.border = border

        page.addAnnotation(annotation)
        undoStack.append(annotation)
    }

    // MARK: - Shape Annotations

    func startShape(at point: CGPoint) {
        drawingStartPoint = point
    }

    func endShape(at endPoint: CGPoint, on page: PDFPage, in pdfView: PDFView) {
        guard let startPoint = drawingStartPoint else { return }

        let convertedStart = pdfView.convert(startPoint, to: page)
        let convertedEnd = pdfView.convert(endPoint, to: page)

        let x = min(convertedStart.x, convertedEnd.x)
        let y = min(convertedStart.y, convertedEnd.y)
        let width = abs(convertedEnd.x - convertedStart.x)
        let height = abs(convertedEnd.y - convertedStart.y)

        guard width > 2, height > 2 else {
            drawingStartPoint = nil
            return
        }

        let bounds = CGRect(x: x, y: y, width: width, height: height)
        let annotation: PDFAnnotation

        switch currentTool {
        case .rectangle:
            annotation = PDFAnnotation(bounds: bounds, forType: .square, withProperties: nil)
            annotation.color = annotationStyle.uiColor
            annotation.interiorColor = annotationStyle.uiColor.withAlphaComponent(0.1)

        case .oval:
            annotation = PDFAnnotation(bounds: bounds, forType: .circle, withProperties: nil)
            annotation.color = annotationStyle.uiColor
            annotation.interiorColor = annotationStyle.uiColor.withAlphaComponent(0.1)

        case .line, .arrow:
            let lineBounds = CGRect(
                x: min(convertedStart.x, convertedEnd.x),
                y: min(convertedStart.y, convertedEnd.y),
                width: max(abs(convertedEnd.x - convertedStart.x), 1),
                height: max(abs(convertedEnd.y - convertedStart.y), 1)
            )
            annotation = PDFAnnotation(bounds: lineBounds, forType: .line, withProperties: nil)
            annotation.color = annotationStyle.opaqueUIColor
            annotation.startPoint = convertedStart
            annotation.endPoint = convertedEnd

            if currentTool == .arrow {
                annotation.endLineStyle = .openArrow
            }

        default:
            drawingStartPoint = nil
            return
        }

        let border = PDFBorder()
        border.lineWidth = annotationStyle.lineWidth
        annotation.border = border

        page.addAnnotation(annotation)
        undoStack.append(annotation)
        drawingStartPoint = nil
    }

    // MARK: - Eraser

    func eraseAnnotation(at point: CGPoint, on page: PDFPage, in pdfView: PDFView) {
        let convertedPoint = pdfView.convert(point, to: page)
        let hitArea = CGRect(x: convertedPoint.x - 10, y: convertedPoint.y - 10, width: 20, height: 20)

        for annotation in page.annotations {
            if annotation.bounds.intersects(hitArea) {
                if annotation.type != "Widget" {
                    page.removeAnnotation(annotation)
                    return
                }
            }
        }
    }

    // MARK: - Signature Placement

    func addSignature(_ image: UIImage, at point: CGPoint, on page: PDFPage, in pdfView: PDFView, size: CGSize = CGSize(width: 150, height: 60)) {
        let convertedPoint = pdfView.convert(point, to: page)
        let bounds = CGRect(
            x: convertedPoint.x - size.width / 2,
            y: convertedPoint.y - size.height / 2,
            width: size.width,
            height: size.height
        )

        let annotation = ImageStampAnnotation(with: image, forBounds: bounds)
        page.addAnnotation(annotation)
        undoStack.append(annotation)
    }

    // MARK: - Undo

    func undoLastAnnotation() {
        guard let lastAnnotation = undoStack.popLast() else { return }
        lastAnnotation.page?.removeAnnotation(lastAnnotation)
    }

    func clearAllAnnotations(on page: PDFPage) {
        let annotations = page.annotations.filter { $0.type != "Widget" }
        for annotation in annotations {
            page.removeAnnotation(annotation)
        }
    }

    func clearAllAnnotations(in document: PDFDocument) {
        for i in 0..<document.pageCount {
            if let page = document.page(at: i) {
                clearAllAnnotations(on: page)
            }
        }
        undoStack.removeAll()
    }
}

// MARK: - Image Stamp Annotation

class ImageStampAnnotation: PDFAnnotation {
    var stampImage: UIImage?

    init(with image: UIImage, forBounds bounds: CGRect) {
        self.stampImage = image
        super.init(bounds: bounds, forType: .stamp, withProperties: nil)
    }

    required init?(coder: NSCoder) {
        super.init(coder: coder)
    }

    override func draw(with box: PDFDisplayBox, in context: CGContext) {
        super.draw(with: box, in: context)

        guard let cgImage = stampImage?.cgImage else { return }

        context.saveGState()
        context.draw(cgImage, in: bounds)
        context.restoreGState()
    }
}
