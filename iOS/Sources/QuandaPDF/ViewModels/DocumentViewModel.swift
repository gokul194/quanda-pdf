import SwiftUI
import PDFKit
import Combine
import UniformTypeIdentifiers

@MainActor
class DocumentViewModel: ObservableObject {
    @Published var pdfDocument: PDFDocument?
    @Published var pdfView: PDFView?
    @Published var currentPageIndex: Int = 0
    @Published var totalPages: Int = 0
    @Published var documentURL: URL?
    @Published var documentTitle: String = "Quanda PDF"
    @Published var isDocumentOpen: Bool = false
    @Published var zoomScale: CGFloat = 1.0
    @Published var isShowingFilePicker: Bool = false
    @Published var searchText: String = ""
    @Published var searchResults: [PDFSelection] = []
    @Published var currentSearchIndex: Int = 0
    @Published var isSearching: Bool = false
    @Published var showThumbnails: Bool = false
    @Published var showBookmarks: Bool = false
    @Published var showAnnotationToolbar: Bool = false
    @Published var showPageManagement: Bool = false
    @Published var showExportSheet: Bool = false
    @Published var showSignatureView: Bool = false
    @Published var toastMessage: String?
    @Published var recentDocuments: [URL] = []

    private var searchCancellable: AnyCancellable?
    private var pageChangeObserver: NSObjectProtocol?

    init() {
        loadRecentDocuments()
    }

    deinit {
        if let observer = pageChangeObserver {
            NotificationCenter.default.removeObserver(observer)
        }
    }

    func setupPDFView(_ view: PDFView) {
        self.pdfView = view
        view.autoScales = true
        view.displayMode = .singlePageContinuous
        view.displayDirection = .vertical
        view.usePageViewController(false)

        pageChangeObserver = NotificationCenter.default.addObserver(
            forName: .PDFViewPageChanged,
            object: view,
            queue: .main
        ) { [weak self] _ in
            Task { @MainActor in
                self?.updateCurrentPage()
            }
        }
    }

    func openDocument(at url: URL) {
        let didStartAccess = url.startAccessingSecurityScopedResource()

        defer {
            if didStartAccess {
                url.stopAccessingSecurityScopedResource()
            }
        }

        guard let document = PDFDocument(url: url) else {
            showToast("Failed to open document")
            return
        }

        self.pdfDocument = document
        self.documentURL = url
        self.documentTitle = url.deletingPathExtension().lastPathComponent
        self.totalPages = document.pageCount
        self.currentPageIndex = 0
        self.isDocumentOpen = true
        self.searchResults = []
        self.searchText = ""

        pdfView?.document = document

        addToRecentDocuments(url)
        showToast("Opened: \(documentTitle)")
    }

    func openDocument(_ document: PDFDocument, title: String = "New Document") {
        self.pdfDocument = document
        self.documentURL = nil
        self.documentTitle = title
        self.totalPages = document.pageCount
        self.currentPageIndex = 0
        self.isDocumentOpen = true
        self.searchResults = []
        self.searchText = ""

        pdfView?.document = document
    }

    func closeDocument() {
        pdfDocument = nil
        pdfView?.document = nil
        documentURL = nil
        documentTitle = "Quanda PDF"
        totalPages = 0
        currentPageIndex = 0
        isDocumentOpen = false
        searchResults = []
        searchText = ""
        showThumbnails = false
        showBookmarks = false
        showAnnotationToolbar = false
    }

    func createNewDocument(pageSize: CGSize = CGSize(width: 612, height: 792)) {
        let document = PDFDocument()
        let page = PDFPage()

        let bounds = CGRect(origin: .zero, size: pageSize)
        let renderer = UIGraphicsImageRenderer(bounds: bounds)
        let image = renderer.image { ctx in
            UIColor.white.setFill()
            ctx.fill(bounds)
        }

        if let newPage = PDFPage(image: image) {
            document.insert(newPage, at: 0)
        } else {
            document.insert(page, at: 0)
        }

        openDocument(document, title: "Untitled")
        showToast("New document created")
    }

    // MARK: - Navigation

    func goToPage(_ index: Int) {
        guard let document = pdfDocument, index >= 0, index < document.pageCount else { return }
        if let page = document.page(at: index) {
            pdfView?.go(to: page)
            currentPageIndex = index
        }
    }

    func goToNextPage() {
        if pdfView?.canGoToNextPage == true {
            pdfView?.goToNextPage(nil)
            updateCurrentPage()
        }
    }

    func goToPreviousPage() {
        if pdfView?.canGoToPreviousPage == true {
            pdfView?.goToPreviousPage(nil)
            updateCurrentPage()
        }
    }

    func goToFirstPage() {
        if pdfView?.canGoToFirstPage == true {
            pdfView?.goToFirstPage(nil)
            updateCurrentPage()
        }
    }

    func goToLastPage() {
        if pdfView?.canGoToLastPage == true {
            pdfView?.goToLastPage(nil)
            updateCurrentPage()
        }
    }

    func updateCurrentPage() {
        guard let currentPage = pdfView?.currentPage,
              let document = pdfDocument else { return }
        if let index = document.index(for: currentPage) as Int? {
            currentPageIndex = index
        }
    }

    // MARK: - Zoom

    func zoomIn() {
        guard let view = pdfView else { return }
        let newScale = min(view.scaleFactor * 1.25, 10.0)
        view.scaleFactor = newScale
        zoomScale = newScale
    }

    func zoomOut() {
        guard let view = pdfView else { return }
        let newScale = max(view.scaleFactor * 0.8, 0.1)
        view.scaleFactor = newScale
        zoomScale = newScale
    }

    func zoomToFit() {
        pdfView?.autoScales = true
        if let scale = pdfView?.scaleFactor {
            zoomScale = scale
        }
    }

    func zoomToActualSize() {
        pdfView?.scaleFactor = 1.0
        zoomScale = 1.0
    }

    // MARK: - Search

    func performSearch() {
        guard let document = pdfDocument, !searchText.isEmpty else {
            searchResults = []
            return
        }

        isSearching = true
        searchResults = []
        currentSearchIndex = 0

        pdfView?.highlightedSelections = nil

        document.beginFindString(searchText, withOptions: [.caseInsensitive])

        searchCancellable = NotificationCenter.default.publisher(for: .PDFDocumentDidEndFind, object: document)
            .receive(on: DispatchQueue.main)
            .sink { [weak self] _ in
                guard let self else { return }
                self.isSearching = false
                if !self.searchResults.isEmpty {
                    self.highlightSearchResult(at: 0)
                }
            }

        NotificationCenter.default.addObserver(
            forName: .PDFDocumentDidFindMatch,
            object: document,
            queue: .main
        ) { [weak self] notification in
            guard let self,
                  let selection = notification.userInfo?["PDFDocumentFoundSelection"] as? PDFSelection else { return }
            Task { @MainActor in
                self.searchResults.append(selection)
            }
        }
    }

    func highlightSearchResult(at index: Int) {
        guard index >= 0, index < searchResults.count else { return }
        currentSearchIndex = index
        let selection = searchResults[index]
        selection.color = UIColor.yellow.withAlphaComponent(0.5)
        pdfView?.highlightedSelections = [selection]
        pdfView?.go(to: selection)
        pdfView?.setCurrentSelection(selection, animate: true)
    }

    func nextSearchResult() {
        guard !searchResults.isEmpty else { return }
        let nextIndex = (currentSearchIndex + 1) % searchResults.count
        highlightSearchResult(at: nextIndex)
    }

    func previousSearchResult() {
        guard !searchResults.isEmpty else { return }
        let prevIndex = currentSearchIndex > 0 ? currentSearchIndex - 1 : searchResults.count - 1
        highlightSearchResult(at: prevIndex)
    }

    func clearSearch() {
        searchText = ""
        searchResults = []
        currentSearchIndex = 0
        pdfView?.highlightedSelections = nil
        pdfView?.clearSelection()
    }

    // MARK: - Page Management

    func rotatePage(at index: Int, by degrees: Int) {
        guard let page = pdfDocument?.page(at: index) else { return }
        page.rotation = (page.rotation + degrees) % 360
        showToast("Page \(index + 1) rotated")
    }

    func deletePage(at index: Int) {
        guard let document = pdfDocument, document.pageCount > 1 else {
            showToast("Cannot delete the only page")
            return
        }
        document.removePage(at: index)
        totalPages = document.pageCount
        if currentPageIndex >= totalPages {
            currentPageIndex = totalPages - 1
        }
        showToast("Page deleted")
    }

    func movePage(from source: Int, to destination: Int) {
        guard let document = pdfDocument,
              let page = document.page(at: source) else { return }

        document.removePage(at: source)
        let adjustedDestination = destination > source ? destination - 1 : destination
        document.insert(page, at: adjustedDestination)
        showToast("Page moved")
    }

    func insertBlankPage(at index: Int, size: CGSize = CGSize(width: 612, height: 792)) {
        guard let document = pdfDocument else { return }

        let renderer = UIGraphicsImageRenderer(bounds: CGRect(origin: .zero, size: size))
        let image = renderer.image { ctx in
            UIColor.white.setFill()
            ctx.fill(CGRect(origin: .zero, size: size))
        }

        if let newPage = PDFPage(image: image) {
            document.insert(newPage, at: index)
            totalPages = document.pageCount
            showToast("Blank page inserted")
        }
    }

    func duplicatePage(at index: Int) {
        guard let document = pdfDocument,
              let page = document.page(at: index) else { return }

        let data = page.dataRepresentation ?? Data()
        if let tempDoc = PDFDocument(data: data), let copiedPage = tempDoc.page(at: 0) {
            document.insert(copiedPage, at: index + 1)
            totalPages = document.pageCount
            showToast("Page duplicated")
        }
    }

    // MARK: - Save

    func saveDocument() {
        guard let document = pdfDocument else { return }

        if let url = documentURL {
            let didAccess = url.startAccessingSecurityScopedResource()
            defer {
                if didAccess {
                    url.stopAccessingSecurityScopedResource()
                }
            }
            if document.write(to: url) {
                showToast("Document saved")
            } else {
                showToast("Failed to save document")
            }
        } else {
            showToast("Use Export to save new documents")
        }
    }

    // MARK: - Form Fields

    func fillFormField(annotation: PDFAnnotation, value: String) {
        annotation.setValue(value, forAnnotationKey: .widgetValue)
        pdfView?.setNeedsDisplay()
    }

    // MARK: - Toast

    func showToast(_ message: String) {
        toastMessage = message
        DispatchQueue.main.asyncAfter(deadline: .now() + 2) { [weak self] in
            if self?.toastMessage == message {
                self?.toastMessage = nil
            }
        }
    }

    // MARK: - Recent Documents

    private func addToRecentDocuments(_ url: URL) {
        recentDocuments.removeAll { $0 == url }
        recentDocuments.insert(url, at: 0)
        if recentDocuments.count > 10 {
            recentDocuments = Array(recentDocuments.prefix(10))
        }
        saveRecentDocuments()
    }

    private func saveRecentDocuments() {
        let bookmarks = recentDocuments.compactMap { url -> Data? in
            try? url.bookmarkData(options: .minimalBookmark, includingResourceValuesForKeys: nil, relativeTo: nil)
        }
        UserDefaults.standard.set(bookmarks, forKey: "QuandaPDF_RecentDocs")
    }

    private func loadRecentDocuments() {
        guard let bookmarks = UserDefaults.standard.array(forKey: "QuandaPDF_RecentDocs") as? [Data] else { return }
        recentDocuments = bookmarks.compactMap { data -> URL? in
            var isStale = false
            return try? URL(resolvingBookmarkData: data, bookmarkDataIsStale: &isStale)
        }
    }

    // MARK: - Document ID

    var documentID: String {
        documentURL?.absoluteString ?? documentTitle
    }
}
