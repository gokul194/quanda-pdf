import SwiftUI
import PDFKit

struct ThumbnailSidebarView: NSViewRepresentable {
    @ObservedObject var viewModel: DocumentViewModel

    func makeNSView(context: Context) -> PDFThumbnailView {
        let thumbnailView = PDFThumbnailView()
        thumbnailView.thumbnailSize = CGSize(width: 120, height: 160)
        thumbnailView.backgroundColor = .clear

        if let pdfView = viewModel.pdfView {
            thumbnailView.pdfView = pdfView
        }

        return thumbnailView
    }

    func updateNSView(_ thumbnailView: PDFThumbnailView, context: Context) {
        if thumbnailView.pdfView !== viewModel.pdfView {
            thumbnailView.pdfView = viewModel.pdfView
        }
    }
}
