import Foundation
import UIKit
import PDFKit

class FileConversionService {

    enum ConversionError: LocalizedError {
        case invalidInput
        case conversionFailed
        case writeFailed
        case unsupportedFormat
        case pageNotFound

        var errorDescription: String? {
            switch self {
            case .invalidInput: return "Invalid input data."
            case .conversionFailed: return "Conversion failed."
            case .writeFailed: return "Failed to write the output file."
            case .unsupportedFormat: return "Unsupported file format."
            case .pageNotFound: return "The specified page was not found."
            }
        }
    }

    // MARK: - PDF to Images

    static func pdfToImages(
        document: PDFDocument,
        pageIndices: [Int]? = nil,
        scale: CGFloat = 2.0
    ) -> [UIImage] {
        let indices = pageIndices ?? Array(0..<document.pageCount)
        var images: [UIImage] = []

        for index in indices {
            guard let page = document.page(at: index) else { continue }
            if let image = renderPageToImage(page: page, scale: scale) {
                images.append(image)
            }
        }

        return images
    }

    static func renderPageToImage(page: PDFPage, scale: CGFloat = 2.0) -> UIImage? {
        let pageRect = page.bounds(for: .mediaBox)
        let scaledSize = CGSize(
            width: pageRect.width * scale,
            height: pageRect.height * scale
        )

        let renderer = UIGraphicsImageRenderer(size: scaledSize)
        return renderer.image { context in
            UIColor.white.setFill()
            context.fill(CGRect(origin: .zero, size: scaledSize))

            context.cgContext.saveGState()
            context.cgContext.translateBy(x: 0, y: scaledSize.height)
            context.cgContext.scaleBy(x: scale, y: -scale)
            page.draw(with: .mediaBox, to: context.cgContext)
            context.cgContext.restoreGState()
        }
    }

    // MARK: - Images to PDF

    static func imagesToPDF(
        images: [UIImage],
        pageSize: CGSize = CGSize(width: 612, height: 792),
        fitToPage: Bool = true
    ) -> PDFDocument? {
        let document = PDFDocument()

        for (index, image) in images.enumerated() {
            if fitToPage {
                let renderer = UIGraphicsImageRenderer(bounds: CGRect(origin: .zero, size: pageSize))
                let pageImage = renderer.image { context in
                    UIColor.white.setFill()
                    context.fill(CGRect(origin: .zero, size: pageSize))

                    let imageAspect = image.size.width / image.size.height
                    let pageAspect = pageSize.width / pageSize.height

                    var drawRect: CGRect
                    if imageAspect > pageAspect {
                        let drawWidth = pageSize.width
                        let drawHeight = drawWidth / imageAspect
                        let yOffset = (pageSize.height - drawHeight) / 2
                        drawRect = CGRect(x: 0, y: yOffset, width: drawWidth, height: drawHeight)
                    } else {
                        let drawHeight = pageSize.height
                        let drawWidth = drawHeight * imageAspect
                        let xOffset = (pageSize.width - drawWidth) / 2
                        drawRect = CGRect(x: xOffset, y: 0, width: drawWidth, height: drawHeight)
                    }

                    image.draw(in: drawRect)
                }

                if let page = PDFPage(image: pageImage) {
                    document.insert(page, at: index)
                }
            } else {
                if let page = PDFPage(image: image) {
                    document.insert(page, at: index)
                }
            }
        }

        return document.pageCount > 0 ? document : nil
    }

    // MARK: - Save PDF to Temporary File

    static func savePDFToTemp(document: PDFDocument, filename: String) -> URL? {
        let tempDir = FileManager.default.temporaryDirectory
        let sanitizedFilename = filename.replacingOccurrences(of: "/", with: "_")
        let url = tempDir.appendingPathComponent("\(sanitizedFilename).pdf")

        if document.write(to: url) {
            return url
        }
        return nil
    }

    // MARK: - Save Image to Temporary File

    static func saveImageToTemp(image: UIImage, filename: String, format: ImageFormat = .png, quality: CGFloat = 0.9) -> URL? {
        let tempDir = FileManager.default.temporaryDirectory
        let sanitizedFilename = filename.replacingOccurrences(of: "/", with: "_")

        switch format {
        case .png:
            let url = tempDir.appendingPathComponent("\(sanitizedFilename).png")
            if let data = image.pngData() {
                try? data.write(to: url)
                return url
            }
        case .jpeg:
            let url = tempDir.appendingPathComponent("\(sanitizedFilename).jpg")
            if let data = image.jpegData(compressionQuality: quality) {
                try? data.write(to: url)
                return url
            }
        }

        return nil
    }

    enum ImageFormat {
        case png
        case jpeg
    }

    // MARK: - Merge PDFs

    static func mergePDFs(_ documents: [PDFDocument]) -> PDFDocument {
        let merged = PDFDocument()
        var pageIndex = 0

        for document in documents {
            for i in 0..<document.pageCount {
                if let page = document.page(at: i) {
                    merged.insert(page, at: pageIndex)
                    pageIndex += 1
                }
            }
        }

        return merged
    }

    // MARK: - Extract Pages

    static func extractPages(from document: PDFDocument, indices: [Int]) -> PDFDocument {
        let extracted = PDFDocument()
        var insertIndex = 0

        for index in indices.sorted() {
            guard index >= 0, index < document.pageCount,
                  let page = document.page(at: index) else { continue }
            extracted.insert(page, at: insertIndex)
            insertIndex += 1
        }

        return extracted
    }

    // MARK: - Create Blank PDF

    static func createBlankPDF(
        pageCount: Int = 1,
        pageSize: CGSize = CGSize(width: 612, height: 792)
    ) -> PDFDocument {
        let document = PDFDocument()

        for i in 0..<pageCount {
            let renderer = UIGraphicsImageRenderer(bounds: CGRect(origin: .zero, size: pageSize))
            let image = renderer.image { context in
                UIColor.white.setFill()
                context.fill(CGRect(origin: .zero, size: pageSize))
            }

            if let page = PDFPage(image: image) {
                document.insert(page, at: i)
            }
        }

        return document
    }

    // MARK: - Flatten Annotations

    static func flattenAnnotations(in document: PDFDocument) -> PDFDocument? {
        guard let data = document.dataRepresentation() else { return nil }

        let flattened = PDFDocument()

        for i in 0..<document.pageCount {
            guard let page = document.page(at: i) else { continue }

            let pageRect = page.bounds(for: .mediaBox)
            let scale: CGFloat = 2.0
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

            if let flatPage = PDFPage(image: image) {
                flattened.insert(flatPage, at: i)
            }
        }

        return flattened.pageCount > 0 ? flattened : nil
    }

    // MARK: - Get Document Metadata

    struct PDFMetadata {
        var title: String?
        var author: String?
        var subject: String?
        var creator: String?
        var pageCount: Int
        var fileSize: Int64?
        var creationDate: Date?
        var modificationDate: Date?
    }

    static func getMetadata(from document: PDFDocument, url: URL? = nil) -> PDFMetadata {
        let attributes = document.documentAttributes ?? [:]

        var metadata = PDFMetadata(
            title: attributes[PDFDocumentAttribute.titleAttribute] as? String,
            author: attributes[PDFDocumentAttribute.authorAttribute] as? String,
            subject: attributes[PDFDocumentAttribute.subjectAttribute] as? String,
            creator: attributes[PDFDocumentAttribute.creatorAttribute] as? String,
            pageCount: document.pageCount,
            creationDate: attributes[PDFDocumentAttribute.creationDateAttribute] as? Date,
            modificationDate: attributes[PDFDocumentAttribute.modificationDateAttribute] as? Date
        )

        if let url = url {
            if let attrs = try? FileManager.default.attributesOfItem(atPath: url.path) {
                metadata.fileSize = attrs[.size] as? Int64
            }
        }

        return metadata
    }

    // MARK: - Clean Up Temp Files

    static func cleanUpTempFiles() {
        let tempDir = FileManager.default.temporaryDirectory
        guard let files = try? FileManager.default.contentsOfDirectory(
            at: tempDir,
            includingPropertiesForKeys: [.creationDateKey],
            options: .skipsHiddenFiles
        ) else { return }

        let cutoffDate = Date().addingTimeInterval(-3600) // 1 hour ago

        for file in files {
            if let attrs = try? file.resourceValues(forKeys: [.creationDateKey]),
               let created = attrs.creationDate,
               created < cutoffDate {
                try? FileManager.default.removeItem(at: file)
            }
        }
    }
}
