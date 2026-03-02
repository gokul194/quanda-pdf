import SwiftUI
import PDFKit

struct SignatureView: View {
    @EnvironmentObject var signatureVM: SignatureViewModel
    @EnvironmentObject var annotationVM: AnnotationViewModel
    @Environment(\.dismiss) var dismiss

    @State private var showDeleteConfirmation = false
    @State private var signatureToDelete: SignatureModel?

    var body: some View {
        NavigationStack {
            List {
                Section {
                    Button(action: {
                        dismiss()
                        DispatchQueue.main.asyncAfter(deadline: .now() + 0.3) {
                            signatureVM.startNewSignature()
                        }
                    }) {
                        HStack(spacing: 12) {
                            Image(systemName: "plus.circle.fill")
                                .foregroundColor(.accentColor)
                                .font(.title3)

                            VStack(alignment: .leading, spacing: 2) {
                                Text("Create New Signature")
                                    .font(.subheadline.weight(.medium))
                                    .foregroundColor(.primary)

                                Text("Draw your signature with touch")
                                    .font(.caption)
                                    .foregroundColor(.secondary)
                            }
                        }
                        .padding(.vertical, 4)
                    }
                }

                if !signatureVM.savedSignatures.isEmpty {
                    Section("Saved Signatures") {
                        ForEach(signatureVM.savedSignatures) { signature in
                            signatureRow(signature)
                        }
                        .onDelete { indexSet in
                            for index in indexSet {
                                let signature = signatureVM.savedSignatures[index]
                                signatureVM.deleteSignature(signature)
                            }
                        }
                    }
                } else {
                    Section {
                        VStack(spacing: 12) {
                            Image(systemName: "signature")
                                .font(.system(size: 36))
                                .foregroundColor(.secondary)

                            Text("No Saved Signatures")
                                .font(.headline)
                                .foregroundColor(.secondary)

                            Text("Create a new signature to get started. Your signatures are saved for reuse across documents.")
                                .font(.caption)
                                .foregroundColor(.secondary)
                                .multilineTextAlignment(.center)
                        }
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, 24)
                    }
                }

                Section {
                    VStack(alignment: .leading, spacing: 8) {
                        Label("How to use signatures", systemImage: "info.circle")
                            .font(.subheadline.weight(.medium))
                            .foregroundColor(.accentColor)

                        VStack(alignment: .leading, spacing: 4) {
                            instructionRow(number: "1", text: "Create or select a signature from the list")
                            instructionRow(number: "2", text: "Tap \"Place on Page\" to enter placement mode")
                            instructionRow(number: "3", text: "Tap anywhere on the PDF to place the signature")
                        }
                    }
                    .padding(.vertical, 4)
                }
            }
            .navigationTitle("Signatures")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .topBarTrailing) {
                    Button("Done") { dismiss() }
                }

                ToolbarItem(placement: .topBarLeading) {
                    if !signatureVM.savedSignatures.isEmpty {
                        EditButton()
                    }
                }
            }
            .alert("Delete Signature?", isPresented: $showDeleteConfirmation) {
                Button("Delete", role: .destructive) {
                    if let sig = signatureToDelete {
                        signatureVM.deleteSignature(sig)
                    }
                    signatureToDelete = nil
                }
                Button("Cancel", role: .cancel) {
                    signatureToDelete = nil
                }
            } message: {
                if let sig = signatureToDelete {
                    Text("Are you sure you want to delete \"\(sig.name)\"? This action cannot be undone.")
                }
            }
        }
    }

    // MARK: - Signature Row

    private func signatureRow(_ signature: SignatureModel) -> some View {
        HStack(spacing: 12) {
            // Signature preview
            if let image = signature.image {
                Image(uiImage: image)
                    .resizable()
                    .aspectRatio(contentMode: .fit)
                    .frame(width: 100, height: 50)
                    .background(Color.white)
                    .cornerRadius(6)
                    .overlay(
                        RoundedRectangle(cornerRadius: 6)
                            .stroke(Color.secondary.opacity(0.2), lineWidth: 1)
                    )
            }

            VStack(alignment: .leading, spacing: 4) {
                Text(signature.name)
                    .font(.subheadline.weight(.medium))

                Text(signature.dateCreated, style: .date)
                    .font(.caption)
                    .foregroundColor(.secondary)
            }

            Spacer()

            // Place button
            Button(action: {
                signatureVM.selectSignatureForPlacement(signature)
                annotationVM.selectTool(.signature)
                dismiss()
            }) {
                Text("Place")
                    .font(.caption.weight(.semibold))
                    .padding(.horizontal, 12)
                    .padding(.vertical, 6)
                    .background(Color.accentColor)
                    .foregroundColor(.white)
                    .cornerRadius(6)
            }
            .buttonStyle(.plain)
        }
        .padding(.vertical, 4)
        .contextMenu {
            Button(action: {
                signatureVM.selectSignatureForPlacement(signature)
                annotationVM.selectTool(.signature)
                dismiss()
            }) {
                Label("Place on Page", systemImage: "hand.tap")
            }

            Divider()

            Button(role: .destructive, action: {
                signatureToDelete = signature
                showDeleteConfirmation = true
            }) {
                Label("Delete", systemImage: "trash")
            }
        }
    }

    // MARK: - Instruction Row

    private func instructionRow(number: String, text: String) -> some View {
        HStack(alignment: .top, spacing: 8) {
            Text(number)
                .font(.caption.weight(.bold))
                .foregroundColor(.white)
                .frame(width: 20, height: 20)
                .background(Circle().fill(Color.accentColor))

            Text(text)
                .font(.caption)
                .foregroundColor(.secondary)
        }
    }
}

struct SignatureView_Previews: PreviewProvider {
    static var previews: some View {
        SignatureView()
            .environmentObject(SignatureViewModel())
            .environmentObject(AnnotationViewModel())
    }
}
