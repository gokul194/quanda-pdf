import PDFKit
import SwiftUI

class SignatureViewModel: ObservableObject {
    @Published var savedSignatures: [SavedSignature] = []
    @Published var currentSignatureImage: NSImage?
    @Published var signatureName: String = ""
    @Published var includeStamp: Bool = true
    @Published var stampName: String = ""
    @Published var verificationResult: DigitalSignatureService.SignatureVerificationResult?
    @Published var signerName: String = ""

    private let storageKey = "saved_signatures"

    init() {
        loadSignatures()
    }

    // MARK: - Signature Storage (UserDefaults)

    func loadSignatures() {
        guard let data = UserDefaults.standard.data(forKey: storageKey),
              let signatures = try? JSONDecoder().decode([SavedSignature].self, from: data)
        else { return }
        savedSignatures = signatures
    }

    func saveCurrentSignature() {
        guard let image = currentSignatureImage,
              let tiffData = image.tiffRepresentation,
              let bitmap = NSBitmapImageRep(data: tiffData),
              let pngData = bitmap.representation(using: .png, properties: [:]),
              !signatureName.isEmpty
        else { return }

        let signature = SavedSignature(name: signatureName, imageData: pngData)
        savedSignatures.append(signature)
        persistSignatures()
        signatureName = ""
        currentSignatureImage = nil
    }

    func deleteSignature(_ signature: SavedSignature) {
        savedSignatures.removeAll { $0.id == signature.id }
        persistSignatures()
    }

    private func persistSignatures() {
        guard let data = try? JSONEncoder().encode(savedSignatures) else { return }
        UserDefaults.standard.set(data, forKey: storageKey)
    }

    // MARK: - Place Signature on PDF

    func placeSignature(_ signature: SavedSignature, on page: PDFPage, at point: CGPoint, size: CGSize) {
        guard let nsImage = NSImage(data: signature.imageData) else { return }

        let bounds = CGRect(
            x: point.x - size.width / 2,
            y: point.y - size.height / 2,
            width: size.width,
            height: size.height
        )

        let annotation = ImageStampAnnotation(
            bounds: bounds,
            image: nsImage
        )
        page.addAnnotation(annotation)

        // Add stamp text below if enabled
        if includeStamp {
            let name = stampName.isEmpty ? signature.name : stampName
            let stampText = "Signed by \(name) on \(Date().formatted(date: .abbreviated, time: .shortened))"
            let stampBounds = CGRect(
                x: bounds.minX,
                y: bounds.minY - 20,
                width: bounds.width,
                height: 16
            )
            let textAnnotation = PDFAnnotation(bounds: stampBounds, forType: .freeText, withProperties: nil)
            textAnnotation.contents = stampText
            textAnnotation.font = NSFont.systemFont(ofSize: 9)
            textAnnotation.fontColor = .secondaryLabelColor
            textAnnotation.color = .clear
            page.addAnnotation(textAnnotation)
        }
    }

    // MARK: - Digital Signing

    func signDocument(_ document: PDFDocument) throws -> Data {
        let name = signerName.isEmpty ? "User" : signerName
        let result = try DigitalSignatureService.signDocument(document, signerName: name)
        return result.signedData
    }

    func verifyDocument(_ document: PDFDocument) {
        verificationResult = DigitalSignatureService.verifyDocument(document)
    }
}

// MARK: - Image Stamp Annotation

class ImageStampAnnotation: PDFAnnotation {
    let stampImage: NSImage

    init(bounds: CGRect, image: NSImage) {
        self.stampImage = image
        super.init(bounds: bounds, forType: .stamp, withProperties: nil)
    }

    required init?(coder: NSCoder) {
        fatalError("init(coder:) not implemented")
    }

    override func draw(with box: PDFDisplayBox, in context: CGContext) {
        guard let cgImage = stampImage.cgImage(forProposedRect: nil, context: nil, hints: nil) else {
            super.draw(with: box, in: context)
            return
        }
        context.draw(cgImage, in: bounds)
    }
}
