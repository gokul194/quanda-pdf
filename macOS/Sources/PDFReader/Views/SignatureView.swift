import SwiftUI
import PDFKit

enum SignatureTab: String, CaseIterable, Identifiable {
    case draw
    case saved
    case digital

    var id: String { rawValue }

    var label: String {
        switch self {
        case .draw: "Draw"
        case .saved: "Saved"
        case .digital: "Digital Sign"
        }
    }

    var systemImage: String {
        switch self {
        case .draw: "pencil.tip"
        case .saved: "square.grid.2x2"
        case .digital: "lock.shield"
        }
    }
}

struct SignatureView: View {
    @ObservedObject var signatureVM: SignatureViewModel
    @ObservedObject var documentVM: DocumentViewModel
    var onPlaceSignature: (SavedSignature) -> Void
    @Environment(\.dismiss) private var dismiss

    @State private var selectedTab: SignatureTab = .draw

    var body: some View {
        VStack(spacing: 0) {
            HStack {
                Text("Signatures")
                    .font(.title2)
                    .fontWeight(.semibold)
                Spacer()
                Button("Done") { dismiss() }
            }
            .padding()

            Picker("", selection: $selectedTab) {
                ForEach(SignatureTab.allCases) { tab in
                    Label(tab.label, systemImage: tab.systemImage).tag(tab)
                }
            }
            .pickerStyle(.segmented)
            .padding(.horizontal)

            Divider().padding(.top, 8)

            tabContent
        }
        .frame(minWidth: 500, minHeight: 450)
    }

    @ViewBuilder
    private var tabContent: some View {
        switch selectedTab {
        case .draw: drawTab
        case .saved: savedTab
        case .digital: digitalTab
        }
    }

    // MARK: - Draw Tab

    private var drawTab: some View {
        VStack(spacing: 12) {
            SignatureCanvasView(signatureImage: $signatureVM.currentSignatureImage)
                .frame(height: 150)
                .padding(.horizontal)

            HStack {
                TextField("Signature name", text: $signatureVM.signatureName)
                    .textFieldStyle(.roundedBorder)
                    .frame(width: 200)

                Button("Clear") {
                    signatureVM.currentSignatureImage = nil
                }
                .buttonStyle(.bordered)

                Button("Save Signature") {
                    signatureVM.saveCurrentSignature()
                }
                .buttonStyle(.borderedProminent)
                .disabled(signatureVM.currentSignatureImage == nil || signatureVM.signatureName.isEmpty)
            }
            .padding(.horizontal)

            Divider()

            Toggle("Include 'Signed by' stamp", isOn: $signatureVM.includeStamp)
                .padding(.horizontal)

            if signatureVM.includeStamp {
                HStack {
                    Text("Name on stamp:")
                    TextField("Name", text: $signatureVM.stampName)
                        .textFieldStyle(.roundedBorder)
                        .frame(width: 200)
                }
                .padding(.horizontal)
            }

            Spacer()
        }
        .padding(.top, 12)
    }

    // MARK: - Saved Tab

    private var savedTab: some View {
        VStack {
            if signatureVM.savedSignatures.isEmpty {
                Spacer()
                Image(systemName: "signature")
                    .font(.system(size: 48))
                    .foregroundStyle(.secondary)
                Text("No saved signatures")
                    .foregroundStyle(.secondary)
                Text("Draw a signature and save it first")
                    .font(.caption)
                    .foregroundStyle(.tertiary)
                Spacer()
            } else {
                ScrollView {
                    LazyVGrid(columns: [GridItem(.adaptive(minimum: 180))], spacing: 12) {
                        ForEach(signatureVM.savedSignatures) { sig in
                            savedSignatureCard(sig)
                        }
                    }
                    .padding()
                }
            }
        }
    }

    private func savedSignatureCard(_ signature: SavedSignature) -> some View {
        VStack(spacing: 8) {
            if let nsImage = NSImage(data: signature.imageData) {
                Image(nsImage: nsImage)
                    .resizable()
                    .aspectRatio(contentMode: .fit)
                    .frame(height: 60)
            }

            Text(signature.name)
                .font(.caption)
                .foregroundStyle(.secondary)

            HStack(spacing: 8) {
                Button("Place") {
                    onPlaceSignature(signature)
                    dismiss()
                }
                .buttonStyle(.borderedProminent)
                .controlSize(.small)
                .disabled(documentVM.pdfDocument == nil)

                Button(role: .destructive) {
                    signatureVM.deleteSignature(signature)
                } label: {
                    Image(systemName: "trash")
                }
                .buttonStyle(.bordered)
                .controlSize(.small)
            }
        }
        .padding()
        .background(.background.secondary)
        .clipShape(RoundedRectangle(cornerRadius: 8))
    }

    // MARK: - Digital Sign Tab

    private var digitalTab: some View {
        VStack(spacing: 16) {
            Spacer()

            Image(systemName: "lock.shield.fill")
                .font(.system(size: 48))
                .foregroundColor(.accentColor)

            HStack {
                Text("Signer name:")
                TextField("Your name", text: $signatureVM.signerName)
                    .textFieldStyle(.roundedBorder)
                    .frame(width: 200)
            }

            HStack(spacing: 12) {
                Button("Sign Document") {
                    guard let doc = documentVM.pdfDocument else { return }
                    do {
                        let signedData = try signatureVM.signDocument(doc)
                        if let signedDoc = PDFDocument(data: signedData) {
                            documentVM.pdfDocument = signedDoc
                            documentVM.pdfView?.document = signedDoc
                        }
                        signatureVM.verifyDocument(documentVM.pdfDocument!)
                    } catch {
                        signatureVM.verificationResult = DigitalSignatureService.SignatureVerificationResult(
                            isSigned: false, isValid: false, signerName: nil, signDate: nil,
                            message: "Signing failed: \(error.localizedDescription)"
                        )
                    }
                }
                .buttonStyle(.borderedProminent)
                .disabled(documentVM.pdfDocument == nil || signatureVM.signerName.isEmpty)

                Button("Verify Signature") {
                    guard let doc = documentVM.pdfDocument else { return }
                    signatureVM.verifyDocument(doc)
                }
                .buttonStyle(.bordered)
                .disabled(documentVM.pdfDocument == nil)
            }

            if let result = signatureVM.verificationResult {
                verificationResultView(result)
            }

            Spacer()
        }
        .padding()
    }

    private func verificationResultView(_ result: DigitalSignatureService.SignatureVerificationResult) -> some View {
        HStack {
            Image(systemName: result.isSigned
                ? (result.isValid == true ? "checkmark.shield.fill" : "xmark.shield.fill")
                : "shield.slash"
            )
            .foregroundStyle(result.isSigned
                ? (result.isValid == true ? .green : .red)
                : .secondary
            )

            Text(result.message)
                .font(.callout)
        }
        .padding()
        .background(.background.secondary)
        .clipShape(RoundedRectangle(cornerRadius: 8))
    }
}
