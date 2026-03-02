import SwiftUI
import PDFKit

struct PasswordProtectionView: View {
    @ObservedObject var documentVM: DocumentViewModel
    @Environment(\.dismiss) private var dismiss

    @State private var ownerPassword: String = ""
    @State private var userPassword: String = ""
    @State private var allowPrinting = true
    @State private var allowCopying = true
    @State private var statusMessage: String?
    @State private var isSuccess = false

    var body: some View {
        VStack(spacing: 16) {
            Text("Password Protection")
                .font(.title2)
                .fontWeight(.semibold)

            VStack(alignment: .leading, spacing: 12) {
                VStack(alignment: .leading, spacing: 4) {
                    Text("Owner Password (required)")
                        .font(.callout)
                        .fontWeight(.medium)
                    SecureField("Password to edit/unlock permissions", text: $ownerPassword)
                        .textFieldStyle(.roundedBorder)
                    Text("Controls who can change document permissions")
                        .font(.caption)
                        .foregroundStyle(.tertiary)
                }

                VStack(alignment: .leading, spacing: 4) {
                    Text("User Password (optional)")
                        .font(.callout)
                        .fontWeight(.medium)
                    SecureField("Password to open document", text: $userPassword)
                        .textFieldStyle(.roundedBorder)
                    Text("If set, users must enter this to open the PDF")
                        .font(.caption)
                        .foregroundStyle(.tertiary)
                }

                Divider()

                Text("Permissions")
                    .font(.callout)
                    .fontWeight(.medium)

                Toggle("Allow printing", isOn: $allowPrinting)
                Toggle("Allow content copying", isOn: $allowCopying)
            }

            if let message = statusMessage {
                HStack {
                    Image(systemName: isSuccess ? "checkmark.circle.fill" : "exclamationmark.triangle.fill")
                        .foregroundStyle(isSuccess ? .green : .red)
                    Text(message)
                        .font(.callout)
                }
                .padding(8)
                .background(.background.secondary)
                .clipShape(RoundedRectangle(cornerRadius: 8))
            }

            HStack {
                Button("Cancel") { dismiss() }
                Spacer()
                Button("Save Protected PDF...") {
                    saveProtectedPDF()
                }
                .buttonStyle(.borderedProminent)
                .disabled(ownerPassword.isEmpty)
            }
        }
        .padding(24)
        .frame(width: 420)
    }

    private func saveProtectedPDF() {
        guard let document = documentVM.pdfDocument else {
            statusMessage = "No document loaded"
            isSuccess = false
            return
        }

        let panel = NSSavePanel()
        panel.allowedContentTypes = [.pdf]
        panel.nameFieldStringValue = documentVM.fileName.replacingOccurrences(
            of: ".pdf", with: "_protected.pdf"
        )

        guard panel.runModal() == .OK, let url = panel.url else { return }

        var options: [PDFDocumentWriteOption: Any] = [
            .ownerPasswordOption: ownerPassword
        ]

        if !userPassword.isEmpty {
            options[.userPasswordOption] = userPassword
        }

        if document.write(to: url, withOptions: options) {
            statusMessage = "Protected PDF saved successfully"
            isSuccess = true
            DispatchQueue.main.asyncAfter(deadline: .now() + 1.5) {
                dismiss()
            }
        } else {
            statusMessage = "Failed to save protected PDF"
            isSuccess = false
        }
    }
}
