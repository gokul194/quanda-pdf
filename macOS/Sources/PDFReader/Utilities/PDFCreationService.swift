import PDFKit
import CoreGraphics
import CoreText
import AppKit

class PDFCreationService {
    enum CreationError: LocalizedError {
        case contextCreationFailed
        case imageLoadFailed
        case documentCreationFailed

        var errorDescription: String? {
            switch self {
            case .contextCreationFailed: "Failed to create PDF rendering context"
            case .imageLoadFailed: "Failed to load image data"
            case .documentCreationFailed: "Failed to create PDF document from rendered data"
            }
        }
    }

    static func createDocument(from pages: [PDFPageContent]) throws -> PDFDocument {
        let mutableData = NSMutableData()
        guard let consumer = CGDataConsumer(data: mutableData as CFMutableData),
              var defaultBox = Optional(CGRect.zero),
              let context = CGContext(consumer: consumer, mediaBox: &defaultBox, nil)
        else {
            throw CreationError.contextCreationFailed
        }

        for pageContent in pages {
            let size = pageContent.effectiveSize
            var mediaBox = CGRect(origin: .zero, size: size)
            context.beginPDFPage([kCGPDFContextMediaBox as String: mediaBox] as CFDictionary)

            // White background
            context.setFillColor(NSColor.white.cgColor)
            context.fill(mediaBox)

            // Draw template
            switch pageContent.template {
            case .blank: break
            case .lined: drawLinedBackground(in: context, size: size)
            case .grid: drawGridBackground(in: context, size: size)
            case .dotGrid: drawDotGridBackground(in: context, size: size)
            }

            // Draw text blocks
            for textBlock in pageContent.textBlocks {
                drawTextBlock(textBlock, in: context, pageHeight: size.height)
            }

            // Draw image blocks
            for imageBlock in pageContent.imageBlocks {
                drawImageBlock(imageBlock, in: context, pageHeight: size.height)
            }

            context.endPDFPage()
        }

        context.closePDF()

        guard let document = PDFDocument(data: mutableData as Data) else {
            throw CreationError.documentCreationFailed
        }
        return document
    }

    static func createBlankPage(size: CGSize, template: PageTemplate) throws -> PDFPage? {
        let content = PDFPageContent(template: template, pageSize: .custom)
        var mutableContent = content
        mutableContent.customWidth = size.width
        mutableContent.customHeight = size.height
        let doc = try createDocument(from: [mutableContent])
        return doc.page(at: 0)
    }

    // MARK: - Template Backgrounds

    static func drawLinedBackground(in context: CGContext, size: CGSize, lineSpacing: CGFloat = 28) {
        context.setStrokeColor(NSColor.systemBlue.withAlphaComponent(0.2).cgColor)
        context.setLineWidth(0.5)

        let margin: CGFloat = 50
        var y = size.height - margin - lineSpacing

        while y > margin {
            context.move(to: CGPoint(x: margin, y: y))
            context.addLine(to: CGPoint(x: size.width - margin, y: y))
            y -= lineSpacing
        }
        context.strokePath()

        // Left margin line
        context.setStrokeColor(NSColor.systemRed.withAlphaComponent(0.3).cgColor)
        context.setLineWidth(0.5)
        context.move(to: CGPoint(x: margin + 20, y: size.height - margin))
        context.addLine(to: CGPoint(x: margin + 20, y: margin))
        context.strokePath()
    }

    static func drawGridBackground(in context: CGContext, size: CGSize, gridSpacing: CGFloat = 20) {
        context.setStrokeColor(NSColor.systemGray.withAlphaComponent(0.2).cgColor)
        context.setLineWidth(0.3)

        let margin: CGFloat = 30

        // Vertical lines
        var x = margin
        while x <= size.width - margin {
            context.move(to: CGPoint(x: x, y: margin))
            context.addLine(to: CGPoint(x: x, y: size.height - margin))
            x += gridSpacing
        }

        // Horizontal lines
        var y = margin
        while y <= size.height - margin {
            context.move(to: CGPoint(x: margin, y: y))
            context.addLine(to: CGPoint(x: size.width - margin, y: y))
            y += gridSpacing
        }

        context.strokePath()
    }

    static func drawDotGridBackground(in context: CGContext, size: CGSize, dotSpacing: CGFloat = 20) {
        context.setFillColor(NSColor.systemGray.withAlphaComponent(0.3).cgColor)

        let margin: CGFloat = 30
        let dotRadius: CGFloat = 1.0

        var x = margin
        while x <= size.width - margin {
            var y = margin
            while y <= size.height - margin {
                context.fillEllipse(in: CGRect(
                    x: x - dotRadius,
                    y: y - dotRadius,
                    width: dotRadius * 2,
                    height: dotRadius * 2
                ))
                y += dotSpacing
            }
            x += dotSpacing
        }
    }

    // MARK: - Content Drawing

    static func drawTextBlock(_ block: TextBlock, in context: CGContext, pageHeight: CGFloat) {
        let font = CTFontCreateWithName(block.fontName as CFString, block.fontSize, nil)
        let paragraphStyle = NSMutableParagraphStyle()
        paragraphStyle.lineBreakMode = .byWordWrapping

        let attributes: [NSAttributedString.Key: Any] = [
            .font: font,
            .foregroundColor: NSColor.black,
            .paragraphStyle: paragraphStyle
        ]
        let attrString = NSAttributedString(string: block.text, attributes: attributes)
        let framesetter = CTFramesetterCreateWithAttributedString(attrString as CFAttributedString)

        // Convert top-left origin to CG bottom-left origin
        let cgY = pageHeight - block.position.y - block.size.height
        let rect = CGRect(
            x: block.position.x,
            y: cgY,
            width: block.size.width,
            height: block.size.height
        )
        let path = CGPath(rect: rect, transform: nil)
        let frame = CTFramesetterCreateFrame(framesetter, CFRangeMake(0, 0), path, nil)
        CTFrameDraw(frame, context)
    }

    static func drawImageBlock(_ block: ImageBlock, in context: CGContext, pageHeight: CGFloat) {
        guard let nsImage = NSImage(data: block.imageData),
              let cgImage = nsImage.cgImage(forProposedRect: nil, context: nil, hints: nil)
        else { return }

        let cgY = pageHeight - block.position.y - block.size.height
        let rect = CGRect(
            x: block.position.x,
            y: cgY,
            width: block.size.width,
            height: block.size.height
        )
        context.draw(cgImage, in: rect)
    }
}
