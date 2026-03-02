import Vision
import PDFKit
import AppKit

class OCRService {
    enum OCRError: LocalizedError {
        case noPage
        case renderFailed
        case recognitionFailed(Error)

        var errorDescription: String? {
            switch self {
            case .noPage: "No page available for OCR"
            case .renderFailed: "Failed to render page for OCR"
            case .recognitionFailed(let error): "OCR failed: \(error.localizedDescription)"
            }
        }
    }

    /// Check if a PDF page has selectable text content
    static func hasSelectableText(_ page: PDFPage) -> Bool {
        guard let text = page.string else { return false }
        return !text.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty
    }

    /// Perform OCR on a single PDF page
    static func recognizeText(
        in page: PDFPage,
        languages: [String] = ["en-US"],
        recognitionLevel: VNRequestTextRecognitionLevel = .accurate
    ) async throws -> String {
        let image = try renderPageToImage(page)

        guard let cgImage = image.cgImage(forProposedRect: nil, context: nil, hints: nil) else {
            throw OCRError.renderFailed
        }

        return try await withCheckedThrowingContinuation { continuation in
            let request = VNRecognizeTextRequest { request, error in
                if let error = error {
                    continuation.resume(throwing: OCRError.recognitionFailed(error))
                    return
                }

                guard let observations = request.results as? [VNRecognizedTextObservation] else {
                    continuation.resume(returning: "")
                    return
                }

                let text = observations.compactMap { observation in
                    observation.topCandidates(1).first?.string
                }.joined(separator: "\n")

                continuation.resume(returning: text)
            }

            request.recognitionLevel = recognitionLevel
            request.recognitionLanguages = languages
            request.usesLanguageCorrection = true

            let handler = VNImageRequestHandler(cgImage: cgImage, options: [:])
            do {
                try handler.perform([request])
            } catch {
                continuation.resume(throwing: OCRError.recognitionFailed(error))
            }
        }
    }

    /// Perform OCR on all pages of a document
    static func recognizeText(
        in document: PDFDocument,
        languages: [String] = ["en-US"],
        progressHandler: ((Int, Int) -> Void)? = nil
    ) async throws -> [Int: String] {
        var results: [Int: String] = [:]
        let total = document.pageCount

        for i in 0..<total {
            guard let page = document.page(at: i) else { continue }
            progressHandler?(i + 1, total)
            let text = try await recognizeText(in: page, languages: languages)
            if !text.isEmpty {
                results[i] = text
            }
        }

        return results
    }

    private static func renderPageToImage(_ page: PDFPage, scale: CGFloat = 2.0) throws -> NSImage {
        let bounds = page.bounds(for: .mediaBox)
        let size = CGSize(width: bounds.width * scale, height: bounds.height * scale)

        let image = NSImage(size: size)
        image.lockFocus()

        guard let context = NSGraphicsContext.current?.cgContext else {
            image.unlockFocus()
            throw OCRError.renderFailed
        }

        context.setFillColor(NSColor.white.cgColor)
        context.fill(CGRect(origin: .zero, size: size))
        context.scaleBy(x: scale, y: scale)

        page.draw(with: .mediaBox, to: context)
        image.unlockFocus()

        return image
    }
}
