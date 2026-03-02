import SwiftUI
import PDFKit

struct PDFKitView: NSViewRepresentable {
    @ObservedObject var viewModel: DocumentViewModel
    @ObservedObject var annotationViewModel: AnnotationViewModel

    func makeCoordinator() -> PDFKitCoordinator {
        PDFKitCoordinator(self)
    }

    func makeNSView(context: Context) -> PDFView {
        let pdfView = PDFView()
        pdfView.autoScales = true
        pdfView.displayMode = .singlePageContinuous
        pdfView.displayDirection = .vertical
        pdfView.backgroundColor = .controlBackgroundColor
        pdfView.delegate = context.coordinator

        viewModel.pdfView = pdfView
        context.coordinator.setupObservers(for: pdfView)

        return pdfView
    }

    func updateNSView(_ pdfView: PDFView, context: Context) {
        if pdfView.document !== viewModel.pdfDocument {
            pdfView.document = viewModel.pdfDocument
            if viewModel.autoScales {
                pdfView.autoScales = true
            }
        }

        if pdfView.displayMode != viewModel.displayMode {
            pdfView.displayMode = viewModel.displayMode
        }
    }
}
