import Foundation
import Vision
import UIKit
import PDFKit

actor OCRService {

    enum OCRError: LocalizedError {
        case imageConversionFailed
        case recognitionFailed(Error)
        case noTextFound
        case pageRenderFailed

        var errorDescription: String? {
            switch self {
            case .imageConversionFailed:
                return "Failed to convert the image for text recognition."
            case .recognitionFailed(let error):
                return "Text recognition failed: \(error.localizedDescription)"
            case .noTextFound:
                return "No text was found in the image."
            case .pageRenderFailed:
                return "Failed to render the PDF page for OCR."
            }
        }
    }

    // MARK: - Recognize Text in UIImage

    func recognizeText(in image: UIImage, languages: [String] = ["en-US"]) async -> String {
        guard let cgImage = image.cgImage else {
            return ""
        }

        return await withCheckedContinuation { continuation in
            let request = VNRecognizeTextRequest { request, error in
                guard error == nil,
                      let observations = request.results as? [VNRecognizedTextObservation] else {
                    continuation.resume(returning: "")
                    return
                }

                let text = observations.compactMap { observation in
                    observation.topCandidates(1).first?.string
                }.joined(separator: "\n")

                continuation.resume(returning: text)
            }

            request.recognitionLevel = .accurate
            request.recognitionLanguages = languages
            request.usesLanguageCorrection = true

            let handler = VNImageRequestHandler(cgImage: cgImage, options: [:])
            do {
                try handler.perform([request])
            } catch {
                continuation.resume(returning: "")
            }
        }
    }

    // MARK: - Recognize Text in PDF Page

    func recognizeText(in page: PDFPage, scale: CGFloat = 2.0) async -> String {
        let pageRect = page.bounds(for: .mediaBox)
        let scaledSize = CGSize(
            width: pageRect.width * scale,
            height: pageRect.height * scale
        )

        let renderer = UIGraphicsImageRenderer(size: scaledSize)
        let image = renderer.image { context in
            UIColor.white.setFill()
            context.fill(CGRect(origin: .zero, size: scaledSize))

            context.cgContext.saveGState()
            context.cgContext.translateBy(x: 0, y: scaledSize.height)
            context.cgContext.scaleBy(x: scale, y: -scale)
            page.draw(with: .mediaBox, to: context.cgContext)
            context.cgContext.restoreGState()
        }

        return await recognizeText(in: image)
    }

    // MARK: - Recognize Text in Full Document

    func recognizeText(in document: PDFDocument, pageRange: Range<Int>? = nil) async -> [Int: String] {
        var results: [Int: String] = [:]
        let range = pageRange ?? (0..<document.pageCount)

        for pageIndex in range {
            guard let page = document.page(at: pageIndex) else { continue }
            let text = await recognizeText(in: page)
            if !text.isEmpty {
                results[pageIndex] = text
            }
        }

        return results
    }

    // MARK: - Recognize Text with Bounding Boxes

    struct RecognizedTextBlock {
        let text: String
        let boundingBox: CGRect
        let confidence: Float
    }

    func recognizeTextBlocks(in image: UIImage) async -> [RecognizedTextBlock] {
        guard let cgImage = image.cgImage else {
            return []
        }

        return await withCheckedContinuation { continuation in
            let request = VNRecognizeTextRequest { request, error in
                guard error == nil,
                      let observations = request.results as? [VNRecognizedTextObservation] else {
                    continuation.resume(returning: [])
                    return
                }

                let blocks = observations.compactMap { observation -> RecognizedTextBlock? in
                    guard let candidate = observation.topCandidates(1).first else { return nil }
                    return RecognizedTextBlock(
                        text: candidate.string,
                        boundingBox: observation.boundingBox,
                        confidence: candidate.confidence
                    )
                }

                continuation.resume(returning: blocks)
            }

            request.recognitionLevel = .accurate
            request.usesLanguageCorrection = true

            let handler = VNImageRequestHandler(cgImage: cgImage, options: [:])
            do {
                try handler.perform([request])
            } catch {
                continuation.resume(returning: [])
            }
        }
    }

    // MARK: - Supported Languages

    func supportedLanguages() -> [String] {
        let revision = VNRecognizeTextRequest.currentRevision
        do {
            let languages = try VNRecognizeTextRequest.supportedRecognitionLanguages(
                for: .accurate,
                revision: revision
            )
            return languages
        } catch {
            return ["en-US"]
        }
    }
}
