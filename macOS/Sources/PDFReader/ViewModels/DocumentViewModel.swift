import PDFKit
import SwiftUI
import Combine

class DocumentViewModel: ObservableObject {
    @Published var pdfDocument: PDFDocument?
    @Published var currentPageIndex: Int = 0
    @Published var totalPages: Int = 0
    @Published var scaleFactor: CGFloat = 1.0
    @Published var autoScales: Bool = true
    @Published var displayMode: PDFDisplayMode = .singlePageContinuous
    @Published var fileName: String = ""
    @Published var fileURL: URL?

    // Search
    @Published var searchText: String = ""
    @Published var searchResults: [PDFSelection] = []
    @Published var currentSearchIndex: Int = 0
    @Published var isSearching: Bool = false

    // Selection
    @Published var currentSelection: PDFSelection?

    // PDF View reference (set by PDFKitView)
    weak var pdfView: PDFView?

    func openFile() {
        let panel = NSOpenPanel()
        panel.allowedContentTypes = [.pdf]
        panel.allowsMultipleSelection = false
        panel.canChooseDirectories = false

        guard panel.runModal() == .OK, let url = panel.url else { return }
        loadDocument(from: url)
    }

    func loadDocument(from url: URL) {
        guard let document = PDFDocument(url: url) else { return }
        self.pdfDocument = document
        self.totalPages = document.pageCount
        self.currentPageIndex = 0
        self.fileName = url.lastPathComponent
        self.fileURL = url
        self.searchResults = []
        self.searchText = ""
    }

    // MARK: - Navigation

    func goToPage(_ index: Int) {
        guard let document = pdfDocument,
              index >= 0, index < document.pageCount,
              let page = document.page(at: index) else { return }
        pdfView?.go(to: page)
        currentPageIndex = index
    }

    func nextPage() {
        goToPage(currentPageIndex + 1)
    }

    func previousPage() {
        goToPage(currentPageIndex - 1)
    }

    func firstPage() {
        goToPage(0)
    }

    func lastPage() {
        goToPage(totalPages - 1)
    }

    // MARK: - Zoom

    func zoomIn() {
        autoScales = false
        pdfView?.autoScales = false
        let newScale = (pdfView?.scaleFactor ?? 1.0) * 1.25
        pdfView?.scaleFactor = newScale
        scaleFactor = newScale
    }

    func zoomOut() {
        autoScales = false
        pdfView?.autoScales = false
        let newScale = (pdfView?.scaleFactor ?? 1.0) / 1.25
        pdfView?.scaleFactor = newScale
        scaleFactor = newScale
    }

    func zoomToFit() {
        autoScales = true
        pdfView?.autoScales = true
        scaleFactor = pdfView?.scaleFactor ?? 1.0
    }

    func setZoom(_ factor: CGFloat) {
        autoScales = false
        pdfView?.autoScales = false
        pdfView?.scaleFactor = factor
        scaleFactor = factor
    }

    // MARK: - Display Mode

    func setDisplayMode(_ mode: PDFDisplayMode) {
        displayMode = mode
        pdfView?.displayMode = mode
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

        let selections = document.findString(searchText, withOptions: .caseInsensitive)
        searchResults = selections
        isSearching = false

        if let first = selections.first {
            first.color = .yellow
            pdfView?.setCurrentSelection(first, animate: true)
            pdfView?.scrollSelectionToVisible(nil)
        }
    }

    func nextSearchResult() {
        guard !searchResults.isEmpty else { return }
        currentSearchIndex = (currentSearchIndex + 1) % searchResults.count
        highlightCurrentSearchResult()
    }

    func previousSearchResult() {
        guard !searchResults.isEmpty else { return }
        currentSearchIndex = (currentSearchIndex - 1 + searchResults.count) % searchResults.count
        highlightCurrentSearchResult()
    }

    private func highlightCurrentSearchResult() {
        let selection = searchResults[currentSearchIndex]
        selection.color = .yellow
        pdfView?.setCurrentSelection(selection, animate: true)
        pdfView?.scrollSelectionToVisible(nil)
    }

    // MARK: - Load Created Document (no file URL)

    func loadCreatedDocument(_ document: PDFDocument, title: String) {
        self.pdfDocument = document
        self.totalPages = document.pageCount
        self.currentPageIndex = 0
        self.fileName = title
        self.fileURL = nil
        self.searchResults = []
        self.searchText = ""
    }
}
