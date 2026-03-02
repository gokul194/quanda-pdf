import PDFKit
import SwiftUI

class PDFKitCoordinator: NSObject, PDFViewDelegate {
    var parent: PDFKitView
    private var pageChangeObserver: Any?
    private var selectionObserver: Any?

    init(_ parent: PDFKitView) {
        self.parent = parent
        super.init()
    }

    func setupObservers(for pdfView: PDFView) {
        pageChangeObserver = NotificationCenter.default.addObserver(
            forName: .PDFViewPageChanged,
            object: pdfView,
            queue: .main
        ) { [weak self] _ in
            guard let self, let page = pdfView.currentPage,
                  let document = pdfView.document else { return }
            let index = document.index(for: page)
            self.parent.viewModel.currentPageIndex = index
        }

        selectionObserver = NotificationCenter.default.addObserver(
            forName: .PDFViewSelectionChanged,
            object: pdfView,
            queue: .main
        ) { [weak self] _ in
            self?.parent.viewModel.currentSelection = pdfView.currentSelection
        }
    }

    func cleanup() {
        if let observer = pageChangeObserver {
            NotificationCenter.default.removeObserver(observer)
        }
        if let observer = selectionObserver {
            NotificationCenter.default.removeObserver(observer)
        }
    }

    deinit {
        cleanup()
    }
}
