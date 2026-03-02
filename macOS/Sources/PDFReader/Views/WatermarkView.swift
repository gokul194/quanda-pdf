import SwiftUI
import PDFKit

struct WatermarkView: View {
    @ObservedObject var documentVM: DocumentViewModel
    @Environment(\.dismiss) private var dismiss

    @State private var watermarkText: String = "CONFIDENTIAL"
    @State private var fontSize: CGFloat = 48
    @State private var opacity: Double = 0.15
    @State private var rotation: Double = -45
    @State private var applyToAll = true

    var body: some View {
        VStack(spacing: 16) {
            Text("Add Watermark")
                .font(.title2)
                .fontWeight(.semibold)

            VStack(alignment: .leading, spacing: 12) {
                HStack {
                    Text("Text:")
                    TextField("Watermark text", text: $watermarkText)
                        .textFieldStyle(.roundedBorder)
                }

                HStack {
                    Text("Font Size:")
                    Slider(value: $fontSize, in: 20...120, step: 2)
                    Text("\(Int(fontSize))pt")
                        .monospacedDigit()
                        .frame(width: 50)
                }

                HStack {
                    Text("Opacity:")
                    Slider(value: $opacity, in: 0.05...0.5, step: 0.05)
                    Text("\(Int(opacity * 100))%")
                        .monospacedDigit()
                        .frame(width: 50)
                }

                HStack {
                    Text("Rotation:")
                    Slider(value: $rotation, in: -90...90, step: 5)
                    Text("\(Int(rotation))\u{00B0}")
                        .monospacedDigit()
                        .frame(width: 50)
                }

                Toggle("Apply to all pages", isOn: $applyToAll)
            }

            HStack {
                Button("Cancel") { dismiss() }
                Spacer()
                Button("Apply Watermark") {
                    applyWatermark()
                    dismiss()
                }
                .buttonStyle(.borderedProminent)
                .disabled(watermarkText.isEmpty)
            }
        }
        .padding(24)
        .frame(width: 420)
    }

    private func applyWatermark() {
        guard let doc = documentVM.pdfDocument else { return }

        if applyToAll {
            for i in 0..<doc.pageCount {
                guard let page = doc.page(at: i) else { continue }
                addWatermarkAnnotation(to: page)
            }
        } else {
            guard let page = doc.page(at: documentVM.currentPageIndex) else { return }
            addWatermarkAnnotation(to: page)
        }
        documentVM.pdfView?.setNeedsDisplay(documentVM.pdfView!.bounds)
    }

    private func addWatermarkAnnotation(to page: PDFPage) {
        let pageBounds = page.bounds(for: .mediaBox)
        let annotation = WatermarkAnnotation(
            bounds: pageBounds,
            text: watermarkText,
            fontSize: fontSize,
            opacity: opacity,
            rotationAngle: rotation
        )
        page.addAnnotation(annotation)
    }
}

class WatermarkAnnotation: PDFAnnotation {
    let watermarkText: String
    let watermarkFontSize: CGFloat
    let watermarkOpacity: Double
    let rotationAngle: Double

    init(bounds: CGRect, text: String, fontSize: CGFloat, opacity: Double, rotationAngle: Double) {
        self.watermarkText = text
        self.watermarkFontSize = fontSize
        self.watermarkOpacity = opacity
        self.rotationAngle = rotationAngle
        super.init(bounds: bounds, forType: .freeText, withProperties: nil)
        self.color = .clear
    }

    required init?(coder: NSCoder) {
        fatalError("init(coder:) not implemented")
    }

    override func draw(with box: PDFDisplayBox, in context: CGContext) {
        context.saveGState()

        let font = NSFont.boldSystemFont(ofSize: watermarkFontSize)
        let attrs: [NSAttributedString.Key: Any] = [
            .font: font,
            .foregroundColor: NSColor.gray.withAlphaComponent(CGFloat(watermarkOpacity))
        ]

        let text = watermarkText as NSString
        let textSize = text.size(withAttributes: attrs)

        let centerX = bounds.midX
        let centerY = bounds.midY

        context.translateBy(x: centerX, y: centerY)
        context.rotate(by: CGFloat(rotationAngle * .pi / 180))
        context.translateBy(x: -textSize.width / 2, y: -textSize.height / 2)

        text.draw(at: .zero, withAttributes: attrs)

        context.restoreGState()
    }
}
