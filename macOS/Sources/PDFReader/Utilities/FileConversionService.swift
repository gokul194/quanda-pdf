import PDFKit
import AppKit
import UniformTypeIdentifiers

class FileConversionService {
    enum ConversionError: LocalizedError {
        case noImage
        case noDocument
        case exportFailed

        var errorDescription: String? {
            switch self {
            case .noImage: "Failed to load image"
            case .noDocument: "No document to convert"
            case .exportFailed: "Export failed"
            }
        }
    }

    // MARK: - Images to PDF

    static func imagesToPDF(urls: [URL]) throws -> PDFDocument {
        let document = PDFDocument()
        for url in urls {
            guard let image = NSImage(contentsOf: url),
                  let page = pdfPageFromImage(image)
            else { continue }
            document.insert(page, at: document.pageCount)
        }
        guard document.pageCount > 0 else { throw ConversionError.noImage }
        return document
    }

    static func imageToPDF(imageData: Data) throws -> PDFDocument {
        guard let image = NSImage(data: imageData),
              let page = pdfPageFromImage(image)
        else { throw ConversionError.noImage }

        let document = PDFDocument()
        document.insert(page, at: 0)
        return document
    }

    private static func pdfPageFromImage(_ image: NSImage) -> PDFPage? {
        let size = image.size
        let mutableData = NSMutableData()
        guard let consumer = CGDataConsumer(data: mutableData as CFMutableData) else { return nil }

        var mediaBox = CGRect(origin: .zero, size: size)
        guard let context = CGContext(consumer: consumer, mediaBox: &mediaBox, nil) else { return nil }

        context.beginPDFPage(nil)
        guard let cgImage = image.cgImage(forProposedRect: nil, context: nil, hints: nil) else {
            context.endPDFPage()
            context.closePDF()
            return nil
        }
        context.draw(cgImage, in: mediaBox)
        context.endPDFPage()
        context.closePDF()

        guard let doc = PDFDocument(data: mutableData as Data) else { return nil }
        return doc.page(at: 0)
    }

    // MARK: - PDF to Text

    static func pdfToText(_ document: PDFDocument) -> String {
        var text = ""
        for i in 0..<document.pageCount {
            if let page = document.page(at: i), let pageText = page.string {
                if !text.isEmpty { text += "\n\n--- Page \(i + 1) ---\n\n" }
                text += pageText
            }
        }
        return text
    }

    static func exportPDFAsText(_ document: PDFDocument, fileName: String) {
        let text = pdfToText(document)
        let panel = NSSavePanel()
        panel.allowedContentTypes = [.plainText]
        panel.nameFieldStringValue = fileName.replacingOccurrences(of: ".pdf", with: ".txt")
        guard panel.runModal() == .OK, let url = panel.url else { return }
        try? text.write(to: url, atomically: true, encoding: .utf8)
    }

    // MARK: - Clipboard to PDF

    static func clipboardToPDF() -> PDFDocument? {
        let pasteboard = NSPasteboard.general

        // Try image from clipboard
        if let image = NSImage(pasteboard: pasteboard),
           let page = pdfPageFromImage(image) {
            let doc = PDFDocument()
            doc.insert(page, at: 0)
            return doc
        }

        // Try text from clipboard
        if let text = pasteboard.string(forType: .string), !text.isEmpty {
            return textToPDF(text)
        }

        return nil
    }

    static func textToPDF(_ text: String, pageSize: CGSize = CGSize(width: 612, height: 792)) -> PDFDocument? {
        let content = PDFPageContent(template: .blank, pageSize: .letter)
        var mutableContent = content
        mutableContent.textBlocks = [
            TextBlock(
                text: text,
                position: CGPoint(x: 50, y: 50),
                size: CGSize(width: pageSize.width - 100, height: pageSize.height - 100),
                fontSize: 12
            )
        ]
        return try? PDFCreationService.createDocument(from: [mutableContent])
    }

    // MARK: - Import Images Dialog

    static func importImagesAsPDF() -> PDFDocument? {
        let panel = NSOpenPanel()
        panel.allowedContentTypes = [.png, .jpeg, .tiff, .bmp, .gif]
        panel.allowsMultipleSelection = true
        panel.message = "Select images to convert to PDF"

        guard panel.runModal() == .OK, !panel.urls.isEmpty else { return nil }
        return try? imagesToPDF(urls: panel.urls)
    }
}
