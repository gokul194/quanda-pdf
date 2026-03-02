import SwiftUI
import PDFKit

@MainActor
class SignatureViewModel: ObservableObject {
    @Published var savedSignatures: [SignatureModel] = []
    @Published var selectedSignature: SignatureModel?
    @Published var isDrawingSignature: Bool = false
    @Published var isPlacingSignature: Bool = false
    @Published var showSignatureManager: Bool = false
    @Published var signatureImage: UIImage?
    @Published var signatureName: String = "My Signature"
    @Published var signatureColor: Color = .black
    @Published var signatureLineWidth: CGFloat = 2.0
    @Published var showSaveConfirmation: Bool = false

    init() {
        loadSignatures()
    }

    func loadSignatures() {
        savedSignatures = SignatureStore.loadAll()
    }

    func saveSignature(image: UIImage, name: String) {
        let signature = SignatureModel(name: name, image: image)
        savedSignatures.append(signature)
        SignatureStore.saveAll(savedSignatures)
    }

    func deleteSignature(_ signature: SignatureModel) {
        savedSignatures.removeAll { $0.id == signature.id }
        SignatureStore.saveAll(savedSignatures)
    }

    func selectSignatureForPlacement(_ signature: SignatureModel) {
        selectedSignature = signature
        signatureImage = signature.image
        isPlacingSignature = true
        showSignatureManager = false
    }

    func startNewSignature() {
        isDrawingSignature = true
        signatureName = "Signature \(savedSignatures.count + 1)"
    }

    func completeSignatureDrawing(image: UIImage) {
        signatureImage = image
        isDrawingSignature = false
        showSaveConfirmation = true
    }

    func confirmSaveSignature() {
        guard let image = signatureImage else { return }
        saveSignature(image: image, name: signatureName)
        showSaveConfirmation = false

        if let saved = savedSignatures.last {
            selectSignatureForPlacement(saved)
        }
    }

    func placeSignature(at point: CGPoint, on page: PDFPage, in pdfView: PDFView, annotationVM: AnnotationViewModel) {
        guard let image = signatureImage else { return }
        annotationVM.addSignature(image, at: point, on: page, in: pdfView)
        isPlacingSignature = false
        signatureImage = nil
        selectedSignature = nil
    }

    func cancelPlacement() {
        isPlacingSignature = false
        signatureImage = nil
        selectedSignature = nil
    }
}
