import SwiftUI
import PDFKit

struct ContentView: View {
    @StateObject private var documentVM = DocumentViewModel()
    @StateObject private var annotationVM = AnnotationViewModel()
    @StateObject private var bookmarkVM = BookmarkViewModel()
    @StateObject private var creationVM = DocumentCreationViewModel()
    @StateObject private var signatureVM = SignatureViewModel()

    @State private var showSidebar = true
    @State private var showSearch = false
    @State private var showExport = false
    @State private var showAnnotationToolbar = false
    @State private var ocrText: String?
    @State private var showOCRSheet = false
    @State private var ocrProgress: String?
    @State private var isOCRRunning = false

    // New feature sheets
    @State private var showDocumentCreation = false
    @State private var showSignature = false
    @State private var showPageManagement = false
    @State private var showPasswordProtection = false
    @State private var showWatermark = false
    @State private var showCompare = false
    @State private var showFormFields = false

    var body: some View {
        mainContent
            .navigationTitle(documentVM.fileName.isEmpty ? "Quanda PDF" : documentVM.fileName)
            .navigationSubtitle(subtitleText)
            .toolbar { mainToolbar }
            .modifier(SheetPresenter(
                documentVM: documentVM,
                creationVM: creationVM,
                signatureVM: signatureVM,
                showExport: $showExport,
                showOCRSheet: $showOCRSheet,
                ocrText: $ocrText,
                isOCRRunning: $isOCRRunning,
                ocrProgress: $ocrProgress,
                showDocumentCreation: $showDocumentCreation,
                showSignature: $showSignature,
                showPageManagement: $showPageManagement,
                showPasswordProtection: $showPasswordProtection,
                showWatermark: $showWatermark,
                showCompare: $showCompare,
                showFormFields: $showFormFields
            ))
            .modifier(CommandNotificationHandler(
                documentVM: documentVM,
                bookmarkVM: bookmarkVM,
                showSearch: $showSearch,
                showExport: $showExport,
                showDocumentCreation: $showDocumentCreation,
                showSignature: $showSignature,
                showPageManagement: $showPageManagement,
                showPasswordProtection: $showPasswordProtection,
                showWatermark: $showWatermark,
                showCompare: $showCompare,
                ocrCurrentPage: ocrCurrentPage,
                ocrEntireDocument: ocrEntireDocument
            ))
            .onChange(of: documentVM.fileURL) { _, newURL in
                bookmarkVM.loadBookmarks(for: newURL)
            }
    }

    private var subtitleText: String {
        guard documentVM.pdfDocument != nil else { return "" }
        return "Page \(documentVM.currentPageIndex + 1) of \(documentVM.totalPages)"
    }

    private var mainContent: some View {
        NavigationSplitView {
            if documentVM.pdfDocument != nil {
                SidebarView(
                    documentViewModel: documentVM,
                    bookmarkViewModel: bookmarkVM
                )
            }
        } detail: {
            detailContent
        }
    }

    private var detailContent: some View {
        VStack(spacing: 0) {
            if showSearch && documentVM.pdfDocument != nil {
                SearchBarView(viewModel: documentVM)
                    .padding(.horizontal, 12)
                    .padding(.vertical, 4)
            }

            if showAnnotationToolbar && documentVM.pdfDocument != nil {
                AnnotationToolbar(
                    annotationViewModel: annotationVM,
                    documentViewModel: documentVM
                )
            }

            if documentVM.pdfDocument != nil {
                PDFKitView(viewModel: documentVM, annotationViewModel: annotationVM)
            } else {
                WelcomeView(viewModel: documentVM)
            }
        }
    }

    // MARK: - Toolbar

    @ToolbarContentBuilder
    private var mainToolbar: some ToolbarContent {
        ToolbarItemGroup(placement: .primaryAction) {
            fileButtons
        }
        ToolbarItemGroup(placement: .primaryAction) {
            navigationButtons
        }
        ToolbarItemGroup(placement: .primaryAction) {
            zoomButtons
        }
        ToolbarItemGroup(placement: .primaryAction) {
            toolButtons
        }
    }

    @ViewBuilder
    private var fileButtons: some View {
        Button(action: { showDocumentCreation = true }) {
            Label("New", systemImage: "doc.badge.plus")
        }
        .help("New Document (\u{2318}N)")

        Button(action: { documentVM.openFile() }) {
            Label("Open", systemImage: "folder")
        }
        .help("Open PDF (\u{2318}O)")
    }

    @ViewBuilder
    private var navigationButtons: some View {
        if documentVM.pdfDocument != nil {
            Button(action: { documentVM.previousPage() }) {
                Label("Previous", systemImage: "chevron.left")
            }
            .disabled(documentVM.currentPageIndex <= 0)

            Text("\(documentVM.currentPageIndex + 1) / \(documentVM.totalPages)")
                .monospacedDigit()
                .frame(minWidth: 60)

            Button(action: { documentVM.nextPage() }) {
                Label("Next", systemImage: "chevron.right")
            }
            .disabled(documentVM.currentPageIndex >= documentVM.totalPages - 1)
        }
    }

    @ViewBuilder
    private var zoomButtons: some View {
        if documentVM.pdfDocument != nil {
            Button(action: { documentVM.zoomOut() }) {
                Label("Zoom Out", systemImage: "minus.magnifyingglass")
            }
            Button(action: { documentVM.zoomToFit() }) {
                Label("Fit", systemImage: "arrow.up.left.and.arrow.down.right")
            }
            Button(action: { documentVM.zoomIn() }) {
                Label("Zoom In", systemImage: "plus.magnifyingglass")
            }
        }
    }

    @ViewBuilder
    private var toolButtons: some View {
        if documentVM.pdfDocument != nil {
            Button(action: { showSearch.toggle() }) {
                Label("Search", systemImage: "magnifyingglass")
            }

            Button {
                bookmarkVM.toggleBookmark(pageIndex: documentVM.currentPageIndex)
            } label: {
                Label("Bookmark", systemImage:
                    bookmarkVM.isBookmarked(pageIndex: documentVM.currentPageIndex)
                        ? "bookmark.fill" : "bookmark"
                )
            }

            Button(action: { showAnnotationToolbar.toggle() }) {
                Label("Annotate", systemImage: "pencil.tip.crop.circle")
            }

            Menu {
                Button("Page Management...") { showPageManagement = true }
                Button("Signatures...") { showSignature = true }
                Button("Form Fields...") { showFormFields = true }
                Divider()
                Button("Watermark...") { showWatermark = true }
                Button("Password Protection...") { showPasswordProtection = true }
                Button("Compare Documents...") { showCompare = true }
                Divider()
                Button("OCR Current Page") { ocrCurrentPage() }
                Button("OCR Entire Document") { ocrEntireDocument() }
                Divider()
                Button("Export as Text...") { exportAsText() }
            } label: {
                Label("Tools", systemImage: "wrench.and.screwdriver")
            }

            Button(action: { showExport = true }) {
                Label("Export", systemImage: "square.and.arrow.up")
            }
        }
    }

    // MARK: - OCR

    private func ocrCurrentPage() {
        guard let document = documentVM.pdfDocument,
              let page = document.page(at: documentVM.currentPageIndex) else { return }
        ocrText = nil
        isOCRRunning = true
        ocrProgress = nil
        showOCRSheet = true

        Task {
            do {
                let text = try await OCRService.recognizeText(in: page)
                await MainActor.run { ocrText = text; isOCRRunning = false }
            } catch {
                await MainActor.run { ocrText = "Error: \(error.localizedDescription)"; isOCRRunning = false }
            }
        }
    }

    private func ocrEntireDocument() {
        guard let document = documentVM.pdfDocument else { return }
        ocrText = nil
        isOCRRunning = true
        ocrProgress = "Starting..."
        showOCRSheet = true

        Task {
            do {
                let results = try await OCRService.recognizeText(in: document) { current, total in
                    Task { @MainActor in ocrProgress = "Page \(current) of \(total)" }
                }
                let combined = results.sorted { $0.key < $1.key }
                    .map { "--- Page \($0.key + 1) ---\n\($0.value)" }
                    .joined(separator: "\n\n")
                await MainActor.run { ocrText = combined.isEmpty ? nil : combined; isOCRRunning = false; ocrProgress = nil }
            } catch {
                await MainActor.run { ocrText = "Error: \(error.localizedDescription)"; isOCRRunning = false; ocrProgress = nil }
            }
        }
    }

    private func exportAsText() {
        guard let doc = documentVM.pdfDocument else { return }
        FileConversionService.exportPDFAsText(doc, fileName: documentVM.fileName)
    }
}

// MARK: - Sheet Presenter

struct SheetPresenter: ViewModifier {
    @ObservedObject var documentVM: DocumentViewModel
    @ObservedObject var creationVM: DocumentCreationViewModel
    @ObservedObject var signatureVM: SignatureViewModel
    @Binding var showExport: Bool
    @Binding var showOCRSheet: Bool
    @Binding var ocrText: String?
    @Binding var isOCRRunning: Bool
    @Binding var ocrProgress: String?
    @Binding var showDocumentCreation: Bool
    @Binding var showSignature: Bool
    @Binding var showPageManagement: Bool
    @Binding var showPasswordProtection: Bool
    @Binding var showWatermark: Bool
    @Binding var showCompare: Bool
    @Binding var showFormFields: Bool

    func body(content: Content) -> some View {
        content
            .sheet(isPresented: $showExport) {
                ExportView(viewModel: documentVM)
            }
            .sheet(isPresented: $showOCRSheet) {
                OCRResultSheet(ocrText: $ocrText, isRunning: $isOCRRunning, progress: $ocrProgress, isPresented: $showOCRSheet)
            }
            .sheet(isPresented: $showDocumentCreation) {
                DocumentCreationView(creationVM: creationVM) { doc, title in
                    documentVM.loadCreatedDocument(doc, title: title)
                }
            }
            .sheet(isPresented: $showSignature) {
                SignatureView(signatureVM: signatureVM, documentVM: documentVM) { signature in
                    guard let page = documentVM.pdfDocument?.page(at: documentVM.currentPageIndex) else { return }
                    let pageBounds = page.bounds(for: .mediaBox)
                    let center = CGPoint(x: pageBounds.midX, y: pageBounds.midY)
                    signatureVM.placeSignature(signature, on: page, at: center, size: CGSize(width: 200, height: 80))
                }
            }
            .sheet(isPresented: $showPageManagement) {
                PageManagementView(documentVM: documentVM)
            }
            .sheet(isPresented: $showPasswordProtection) {
                PasswordProtectionView(documentVM: documentVM)
            }
            .sheet(isPresented: $showWatermark) {
                WatermarkView(documentVM: documentVM)
            }
            .sheet(isPresented: $showCompare) {
                DocumentCompareView(documentVM: documentVM)
            }
            .sheet(isPresented: $showFormFields) {
                FormFieldView(documentVM: documentVM)
            }
    }
}

// MARK: - OCR Result Sheet

struct OCRResultSheet: View {
    @Binding var ocrText: String?
    @Binding var isRunning: Bool
    @Binding var progress: String?
    @Binding var isPresented: Bool

    var body: some View {
        VStack(spacing: 16) {
            headerRow
            contentArea
        }
        .padding(24)
        .frame(minWidth: 500, minHeight: 400)
    }

    private var headerRow: some View {
        HStack {
            Text("OCR Results").font(.title2).fontWeight(.semibold)
            Spacer()
            if isRunning {
                ProgressView().controlSize(.small)
                if let progress { Text(progress).font(.caption).foregroundStyle(.secondary) }
            }
        }
    }

    @ViewBuilder
    private var contentArea: some View {
        if let text = ocrText, !text.isEmpty {
            ScrollView {
                Text(text).textSelection(.enabled).frame(maxWidth: .infinity, alignment: .leading).padding()
            }
            .background(.background.secondary)
            .clipShape(RoundedRectangle(cornerRadius: 8))
            HStack {
                Button("Copy to Clipboard") {
                    NSPasteboard.general.clearContents()
                    NSPasteboard.general.setString(text, forType: .string)
                }
                .buttonStyle(.borderedProminent)
                Button("Close") { isPresented = false }
            }
        } else if !isRunning {
            Text("No text was recognized.").foregroundStyle(.secondary).padding()
            Button("Close") { isPresented = false }
        }
    }
}

// MARK: - Command Notification Handlers (split to help Swift type checker)

struct CoreCommandHandler: ViewModifier {
    @ObservedObject var documentVM: DocumentViewModel
    @ObservedObject var bookmarkVM: BookmarkViewModel
    @Binding var showSearch: Bool
    @Binding var showExport: Bool
    @Binding var showDocumentCreation: Bool
    var ocrCurrentPage: () -> Void
    var ocrEntireDocument: () -> Void

    func body(content: Content) -> some View {
        content
            .onReceive(NotificationCenter.default.publisher(for: .openFile)) { _ in documentVM.openFile() }
            .onReceive(NotificationCenter.default.publisher(for: .newDocument)) { _ in showDocumentCreation = true }
            .onReceive(NotificationCenter.default.publisher(for: .importImages)) { _ in handleImportImages() }
            .onReceive(NotificationCenter.default.publisher(for: .clipboardToPDF)) { _ in handleClipboard() }
            .onReceive(NotificationCenter.default.publisher(for: .zoomIn)) { _ in documentVM.zoomIn() }
            .onReceive(NotificationCenter.default.publisher(for: .zoomOut)) { _ in documentVM.zoomOut() }
            .onReceive(NotificationCenter.default.publisher(for: .zoomToFit)) { _ in documentVM.zoomToFit() }
            .onReceive(NotificationCenter.default.publisher(for: .nextPage)) { _ in documentVM.nextPage() }
            .onReceive(NotificationCenter.default.publisher(for: .previousPage)) { _ in documentVM.previousPage() }
            .onReceive(NotificationCenter.default.publisher(for: .firstPage)) { _ in documentVM.firstPage() }
            .onReceive(NotificationCenter.default.publisher(for: .lastPage)) { _ in documentVM.lastPage() }
            .onReceive(NotificationCenter.default.publisher(for: .toggleSearch)) { _ in showSearch.toggle() }
            .onReceive(NotificationCenter.default.publisher(for: .toggleBookmark)) { _ in
                bookmarkVM.toggleBookmark(pageIndex: documentVM.currentPageIndex)
            }
            .onReceive(NotificationCenter.default.publisher(for: .ocrCurrentPage)) { _ in ocrCurrentPage() }
            .onReceive(NotificationCenter.default.publisher(for: .ocrDocument)) { _ in ocrEntireDocument() }
            .onReceive(NotificationCenter.default.publisher(for: .showExport)) { _ in showExport = true }
    }

    private func handleImportImages() {
        if let doc = FileConversionService.importImagesAsPDF() {
            documentVM.loadCreatedDocument(doc, title: "Imported Images")
        }
    }

    private func handleClipboard() {
        if let doc = FileConversionService.clipboardToPDF() {
            documentVM.loadCreatedDocument(doc, title: "From Clipboard")
        }
    }
}

struct ToolCommandHandler: ViewModifier {
    @ObservedObject var documentVM: DocumentViewModel
    @Binding var showSignature: Bool
    @Binding var showPageManagement: Bool
    @Binding var showPasswordProtection: Bool
    @Binding var showWatermark: Bool
    @Binding var showCompare: Bool

    func body(content: Content) -> some View {
        content
            .onReceive(NotificationCenter.default.publisher(for: .showSignature)) { _ in showSignature = true }
            .onReceive(NotificationCenter.default.publisher(for: .showPageManagement)) { _ in showPageManagement = true }
            .onReceive(NotificationCenter.default.publisher(for: .showPasswordProtection)) { _ in showPasswordProtection = true }
            .onReceive(NotificationCenter.default.publisher(for: .showWatermark)) { _ in showWatermark = true }
            .onReceive(NotificationCenter.default.publisher(for: .showCompare)) { _ in showCompare = true }
            .onReceive(NotificationCenter.default.publisher(for: .exportAsText)) { _ in
                guard let doc = documentVM.pdfDocument else { return }
                FileConversionService.exportPDFAsText(doc, fileName: documentVM.fileName)
            }
            .onReceive(NotificationCenter.default.publisher(for: .setDisplayMode)) { notification in
                guard let mode = notification.object as? PDFDisplayModeValue else { return }
                switch mode {
                case .singlePage: documentVM.setDisplayMode(.singlePage)
                case .singlePageContinuous: documentVM.setDisplayMode(.singlePageContinuous)
                case .twoUp: documentVM.setDisplayMode(.twoUp)
                case .twoUpContinuous: documentVM.setDisplayMode(.twoUpContinuous)
                }
            }
    }
}

// Convenience type alias
struct CommandNotificationHandler: ViewModifier {
    @ObservedObject var documentVM: DocumentViewModel
    @ObservedObject var bookmarkVM: BookmarkViewModel
    @Binding var showSearch: Bool
    @Binding var showExport: Bool
    @Binding var showDocumentCreation: Bool
    @Binding var showSignature: Bool
    @Binding var showPageManagement: Bool
    @Binding var showPasswordProtection: Bool
    @Binding var showWatermark: Bool
    @Binding var showCompare: Bool
    var ocrCurrentPage: () -> Void
    var ocrEntireDocument: () -> Void

    func body(content: Content) -> some View {
        content
            .modifier(CoreCommandHandler(
                documentVM: documentVM,
                bookmarkVM: bookmarkVM,
                showSearch: $showSearch,
                showExport: $showExport,
                showDocumentCreation: $showDocumentCreation,
                ocrCurrentPage: ocrCurrentPage,
                ocrEntireDocument: ocrEntireDocument
            ))
            .modifier(ToolCommandHandler(
                documentVM: documentVM,
                showSignature: $showSignature,
                showPageManagement: $showPageManagement,
                showPasswordProtection: $showPasswordProtection,
                showWatermark: $showWatermark,
                showCompare: $showCompare
            ))
    }
}
