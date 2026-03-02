import SwiftUI
import PDFKit

struct PDFKitView: UIViewRepresentable {
    @EnvironmentObject var documentVM: DocumentViewModel
    @EnvironmentObject var annotationVM: AnnotationViewModel
    @EnvironmentObject var signatureVM: SignatureViewModel

    func makeUIView(context: Context) -> PDFView {
        let pdfView = PDFView()
        pdfView.delegate = context.coordinator
        pdfView.autoScales = true
        pdfView.displayMode = .singlePageContinuous
        pdfView.displayDirection = .vertical
        pdfView.usePageViewController(false)
        pdfView.backgroundColor = UIColor.systemBackground
        pdfView.pageBreakMargins = UIEdgeInsets(top: 10, left: 10, bottom: 10, right: 10)

        let tapGesture = UITapGestureRecognizer(target: context.coordinator, action: #selector(Coordinator.handleTap(_:)))
        tapGesture.numberOfTapsRequired = 1
        tapGesture.delegate = context.coordinator
        pdfView.addGestureRecognizer(tapGesture)

        let panGesture = UIPanGestureRecognizer(target: context.coordinator, action: #selector(Coordinator.handlePan(_:)))
        panGesture.minimumNumberOfTouches = 1
        panGesture.maximumNumberOfTouches = 1
        panGesture.delegate = context.coordinator
        pdfView.addGestureRecognizer(panGesture)

        documentVM.setupPDFView(pdfView)
        annotationVM.setPDFView(pdfView)

        return pdfView
    }

    func updateUIView(_ pdfView: PDFView, context: Context) {
        if pdfView.document !== documentVM.pdfDocument {
            pdfView.document = documentVM.pdfDocument
        }
        context.coordinator.annotationVM = annotationVM
        context.coordinator.signatureVM = signatureVM
        context.coordinator.documentVM = documentVM
    }

    func makeCoordinator() -> Coordinator {
        Coordinator(documentVM: documentVM, annotationVM: annotationVM, signatureVM: signatureVM)
    }

    class Coordinator: NSObject, PDFViewDelegate, UIGestureRecognizerDelegate {
        var documentVM: DocumentViewModel
        var annotationVM: AnnotationViewModel
        var signatureVM: SignatureViewModel
        private var isPanning: Bool = false

        init(documentVM: DocumentViewModel, annotationVM: AnnotationViewModel, signatureVM: SignatureViewModel) {
            self.documentVM = documentVM
            self.annotationVM = annotationVM
            self.signatureVM = signatureVM
            super.init()
        }

        @objc func handleTap(_ gesture: UITapGestureRecognizer) {
            guard let pdfView = gesture.view as? PDFView else { return }
            let location = gesture.location(in: pdfView)

            guard let page = pdfView.page(for: location, nearest: true) else { return }
            let pagePoint = pdfView.convert(location, to: page)

            Task { @MainActor in
                switch annotationVM.currentTool {
                case .note:
                    annotationVM.addNoteAnnotation(at: pagePoint, on: page)

                case .text:
                    annotationVM.addTextAnnotation(at: location, on: page, in: pdfView)

                case .eraser:
                    annotationVM.eraseAnnotation(at: location, on: page, in: pdfView)

                case .highlight, .underline, .strikethrough:
                    annotationVM.addMarkupAnnotation(to: pdfView)

                case .signature:
                    if signatureVM.isPlacingSignature {
                        signatureVM.placeSignature(at: location, on: page, in: pdfView, annotationVM: annotationVM)
                    }

                default:
                    break
                }
            }
        }

        @objc func handlePan(_ gesture: UIPanGestureRecognizer) {
            guard let pdfView = gesture.view as? PDFView else { return }
            let location = gesture.location(in: pdfView)

            Task { @MainActor in
                let tool = annotationVM.currentTool

                guard tool == .freehand || tool == .rectangle || tool == .oval || tool == .line || tool == .arrow else {
                    return
                }

                switch gesture.state {
                case .began:
                    isPanning = true
                    if tool == .freehand {
                        annotationVM.startFreehandPath(at: location)
                    } else {
                        annotationVM.startShape(at: location)
                    }

                case .changed:
                    if tool == .freehand {
                        annotationVM.continueFreehandPath(to: location)
                    }

                case .ended, .cancelled:
                    isPanning = false
                    guard let page = pdfView.page(for: location, nearest: true) else { return }

                    if tool == .freehand {
                        annotationVM.endFreehandPath(on: page, in: pdfView)
                    } else {
                        annotationVM.endShape(at: location, on: page, in: pdfView)
                    }

                default:
                    break
                }
            }
        }

        // MARK: - UIGestureRecognizerDelegate

        func gestureRecognizer(_ gestureRecognizer: UIGestureRecognizer, shouldRecognizeSimultaneouslyWith otherGestureRecognizer: UIGestureRecognizer) -> Bool {
            if annotationVM.currentTool != .none {
                return false
            }
            return true
        }

        func gestureRecognizerShouldBegin(_ gestureRecognizer: UIGestureRecognizer) -> Bool {
            if gestureRecognizer is UIPanGestureRecognizer {
                let tool = annotationVM.currentTool
                return tool == .freehand || tool == .rectangle || tool == .oval || tool == .line || tool == .arrow
            }
            if gestureRecognizer is UITapGestureRecognizer {
                return annotationVM.currentTool != .none || signatureVM.isPlacingSignature
            }
            return true
        }

        // MARK: - PDFViewDelegate

        func pdfViewWillClick(onLink sender: PDFView, with url: URL) {
            UIApplication.shared.open(url)
        }
    }
}

struct PDFKitView_Previews: PreviewProvider {
    static var previews: some View {
        PDFKitView()
            .environmentObject(DocumentViewModel())
            .environmentObject(AnnotationViewModel())
            .environmentObject(SignatureViewModel())
    }
}
