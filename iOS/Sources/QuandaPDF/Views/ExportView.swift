import SwiftUI
import PDFKit
import UniformTypeIdentifiers

struct ExportView: View {
    @EnvironmentObject var documentVM: DocumentViewModel
    @Environment(\.dismiss) var dismiss

    @State private var exportFormat: ExportFormat = .pdf
    @State private var exportRange: ExportRange = .allPages
    @State private var startPage: Int = 1
    @State private var endPage: Int = 1
    @State private var imageQuality: Double = 0.9
    @State private var imageScale: Double = 2.0
    @State private var isExporting = false
    @State private var showShareSheet = false
    @State private var exportedURL: URL?
    @State private var exportError: String?
    @State private var showOCR = false
    @State private var ocrText: String = ""
    @State private var isPerformingOCR = false

    enum ExportFormat: String, CaseIterable, Identifiable {
        case pdf = "PDF"
        case image = "Image (PNG)"
        case jpeg = "Image (JPEG)"

        var id: String { rawValue }
    }

    enum ExportRange: String, CaseIterable, Identifiable {
        case allPages = "All Pages"
        case currentPage = "Current Page"
        case pageRange = "Page Range"

        var id: String { rawValue }
    }

    var body: some View {
        NavigationStack {
            Form {
                // Export Format
                Section("Export Format") {
                    Picker("Format", selection: $exportFormat) {
                        ForEach(ExportFormat.allCases) { format in
                            Text(format.rawValue).tag(format)
                        }
                    }
                    .pickerStyle(.segmented)
                }

                // Page Range
                Section("Pages") {
                    Picker("Range", selection: $exportRange) {
                        ForEach(ExportRange.allCases) { range in
                            Text(range.rawValue).tag(range)
                        }
                    }

                    if exportRange == .pageRange {
                        HStack {
                            Text("From:")
                            TextField("Start", value: $startPage, format: .number)
                                .keyboardType(.numberPad)
                                .textFieldStyle(.roundedBorder)
                                .frame(width: 60)

                            Spacer()

                            Text("To:")
                            TextField("End", value: $endPage, format: .number)
                                .keyboardType(.numberPad)
                                .textFieldStyle(.roundedBorder)
                                .frame(width: 60)
                        }

                        Text("Total pages: \(documentVM.totalPages)")
                            .font(.caption)
                            .foregroundColor(.secondary)
                    }
                }

                // Image Options
                if exportFormat == .image || exportFormat == .jpeg {
                    Section("Image Options") {
                        HStack {
                            Text("Scale")
                            Spacer()
                            Text("\(String(format: "%.0f", imageScale))x")
                                .foregroundColor(.secondary)
                        }
                        Slider(value: $imageScale, in: 1...4, step: 0.5)

                        if exportFormat == .jpeg {
                            HStack {
                                Text("Quality")
                                Spacer()
                                Text("\(Int(imageQuality * 100))%")
                                    .foregroundColor(.secondary)
                            }
                            Slider(value: $imageQuality, in: 0.1...1.0, step: 0.1)
                        }
                    }
                }

                // OCR Section
                Section("Text Recognition (OCR)") {
                    Button(action: performOCR) {
                        HStack {
                            Image(systemName: "text.viewfinder")
                            Text(isPerformingOCR ? "Recognizing Text..." : "Extract Text from Current Page")

                            if isPerformingOCR {
                                Spacer()
                                ProgressView()
                            }
                        }
                    }
                    .disabled(isPerformingOCR)

                    if !ocrText.isEmpty {
                        VStack(alignment: .leading, spacing: 8) {
                            HStack {
                                Text("Recognized Text")
                                    .font(.subheadline.weight(.medium))
                                Spacer()
                                Button(action: {
                                    UIPasteboard.general.string = ocrText
                                    documentVM.showToast("Text copied to clipboard")
                                }) {
                                    Image(systemName: "doc.on.doc")
                                        .font(.caption)
                                }
                            }

                            ScrollView {
                                Text(ocrText)
                                    .font(.caption)
                                    .foregroundColor(.secondary)
                                    .frame(maxWidth: .infinity, alignment: .leading)
                                    .textSelection(.enabled)
                            }
                            .frame(maxHeight: 200)
                        }
                    }
                }

                // Export Button
                Section {
                    Button(action: exportDocument) {
                        HStack {
                            Spacer()
                            if isExporting {
                                ProgressView()
                                    .padding(.trailing, 8)
                            }
                            Text(isExporting ? "Exporting..." : "Export")
                                .font(.headline)
                            Spacer()
                        }
                        .padding(.vertical, 4)
                    }
                    .disabled(isExporting)
                }

                if let error = exportError {
                    Section {
                        Text(error)
                            .foregroundColor(.red)
                            .font(.caption)
                    }
                }
            }
            .navigationTitle("Export")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Cancel") { dismiss() }
                }
            }
            .sheet(isPresented: $showShareSheet) {
                if let url = exportedURL {
                    ShareSheet(activityItems: [url])
                }
            }
            .onAppear {
                endPage = documentVM.totalPages
            }
        }
    }

    // MARK: - Export

    private func exportDocument() {
        guard let document = documentVM.pdfDocument else {
            exportError = "No document to export"
            return
        }

        isExporting = true
        exportError = nil

        Task {
            do {
                let url: URL

                switch exportFormat {
                case .pdf:
                    url = try await exportAsPDF(document: document)
                case .image:
                    url = try await exportAsImage(document: document, format: .png)
                case .jpeg:
                    url = try await exportAsImage(document: document, format: .jpeg)
                }

                await MainActor.run {
                    exportedURL = url
                    isExporting = false
                    showShareSheet = true
                }
            } catch {
                await MainActor.run {
                    exportError = error.localizedDescription
                    isExporting = false
                }
            }
        }
    }

    private func exportAsPDF(document: PDFDocument) async throws -> URL {
        let tempDir = FileManager.default.temporaryDirectory
        let fileName = "\(documentVM.documentTitle)_exported.pdf"
        let url = tempDir.appendingPathComponent(fileName)

        let exportDoc: PDFDocument

        switch exportRange {
        case .allPages:
            exportDoc = document

        case .currentPage:
            exportDoc = PDFDocument()
            if let page = document.page(at: documentVM.currentPageIndex) {
                exportDoc.insert(page, at: 0)
            }

        case .pageRange:
            exportDoc = PDFDocument()
            let start = max(0, startPage - 1)
            let end = min(endPage - 1, document.pageCount - 1)
            var insertIndex = 0
            for i in start...end {
                if let page = document.page(at: i) {
                    exportDoc.insert(page, at: insertIndex)
                    insertIndex += 1
                }
            }
        }

        guard exportDoc.write(to: url) else {
            throw ExportError.writeFailed
        }

        return url
    }

    enum ImageFormat {
        case png, jpeg
    }

    private func exportAsImage(document: PDFDocument, format: ImageFormat) async throws -> URL {
        let tempDir = FileManager.default.temporaryDirectory
        let ext = format == .png ? "png" : "jpg"

        let pages: [Int]
        switch exportRange {
        case .allPages:
            pages = Array(0..<document.pageCount)
        case .currentPage:
            pages = [documentVM.currentPageIndex]
        case .pageRange:
            let start = max(0, startPage - 1)
            let end = min(endPage - 1, document.pageCount - 1)
            pages = Array(start...end)
        }

        if pages.count == 1 {
            guard let page = document.page(at: pages[0]) else {
                throw ExportError.pageNotFound
            }

            let image = renderPageToImage(page: page, scale: imageScale)
            let fileName = "\(documentVM.documentTitle)_page\(pages[0] + 1).\(ext)"
            let url = tempDir.appendingPathComponent(fileName)

            let data: Data?
            switch format {
            case .png:
                data = image?.pngData()
            case .jpeg:
                data = image?.jpegData(compressionQuality: imageQuality)
            }

            guard let imageData = data else {
                throw ExportError.renderFailed
            }

            try imageData.write(to: url)
            return url
        } else {
            // Multiple pages: create a zip-like folder
            let folderName = "\(documentVM.documentTitle)_images"
            let folderURL = tempDir.appendingPathComponent(folderName)
            try? FileManager.default.removeItem(at: folderURL)
            try FileManager.default.createDirectory(at: folderURL, withIntermediateDirectories: true)

            for pageIndex in pages {
                guard let page = document.page(at: pageIndex) else { continue }
                let image = renderPageToImage(page: page, scale: imageScale)
                let fileName = "page_\(pageIndex + 1).\(ext)"
                let fileURL = folderURL.appendingPathComponent(fileName)

                let data: Data?
                switch format {
                case .png:
                    data = image?.pngData()
                case .jpeg:
                    data = image?.jpegData(compressionQuality: imageQuality)
                }

                if let imageData = data {
                    try imageData.write(to: fileURL)
                }
            }

            return folderURL
        }
    }

    private func renderPageToImage(page: PDFPage, scale: Double) -> UIImage? {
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

    // MARK: - OCR

    private func performOCR() {
        guard let document = documentVM.pdfDocument,
              let page = document.page(at: documentVM.currentPageIndex) else { return }

        isPerformingOCR = true
        ocrText = ""

        let pageRect = page.bounds(for: .mediaBox)
        let scale: CGFloat = 2.0
        let scaledSize = CGSize(width: pageRect.width * scale, height: pageRect.height * scale)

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

        Task {
            let service = OCRService()
            let text = await service.recognizeText(in: image)
            await MainActor.run {
                ocrText = text
                isPerformingOCR = false
            }
        }
    }

    enum ExportError: LocalizedError {
        case writeFailed
        case pageNotFound
        case renderFailed

        var errorDescription: String? {
            switch self {
            case .writeFailed: return "Failed to write the exported file."
            case .pageNotFound: return "The specified page was not found."
            case .renderFailed: return "Failed to render the page as an image."
            }
        }
    }
}

// MARK: - Share Sheet

struct ShareSheet: UIViewControllerRepresentable {
    let activityItems: [Any]
    var applicationActivities: [UIActivity]? = nil

    func makeUIViewController(context: Context) -> UIActivityViewController {
        let controller = UIActivityViewController(
            activityItems: activityItems,
            applicationActivities: applicationActivities
        )
        return controller
    }

    func updateUIViewController(_ uiViewController: UIActivityViewController, context: Context) {}
}

struct ExportView_Previews: PreviewProvider {
    static var previews: some View {
        ExportView()
            .environmentObject(DocumentViewModel())
    }
}
