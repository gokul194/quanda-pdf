import SwiftUI
import UniformTypeIdentifiers

struct WelcomeView: View {
    @ObservedObject var viewModel: DocumentViewModel
    @State private var isTargeted = false

    var body: some View {
        VStack(spacing: 20) {
            Image(systemName: "doc.text.fill")
                .font(.system(size: 64))
                .foregroundStyle(.secondary)

            Text("Open a PDF to get started")
                .font(.title2)
                .foregroundStyle(.secondary)

            Text("Drag & drop a file here or use File > Open")
                .font(.callout)
                .foregroundStyle(.tertiary)

            Button("Open PDF...") {
                viewModel.openFile()
            }
            .buttonStyle(.borderedProminent)
            .controlSize(.large)
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .background {
            RoundedRectangle(cornerRadius: 12)
                .strokeBorder(
                    style: StrokeStyle(lineWidth: 2, dash: [8])
                )
                .foregroundStyle(isTargeted ? .blue : .clear)
                .padding(20)
        }
        .onDrop(of: [.pdf, .fileURL], isTargeted: $isTargeted) { providers in
            handleDrop(providers)
        }
    }

    private func handleDrop(_ providers: [NSItemProvider]) -> Bool {
        guard let provider = providers.first else { return false }

        if provider.hasItemConformingToTypeIdentifier(UTType.pdf.identifier) {
            provider.loadItem(forTypeIdentifier: UTType.pdf.identifier) { data, _ in
                if let url = data as? URL {
                    DispatchQueue.main.async {
                        viewModel.loadDocument(from: url)
                    }
                }
            }
            return true
        }

        if provider.hasItemConformingToTypeIdentifier(UTType.fileURL.identifier) {
            provider.loadItem(forTypeIdentifier: UTType.fileURL.identifier) { data, _ in
                if let urlData = data as? Data,
                   let url = URL(dataRepresentation: urlData, relativeTo: nil),
                   url.pathExtension.lowercased() == "pdf" {
                    DispatchQueue.main.async {
                        viewModel.loadDocument(from: url)
                    }
                }
            }
            return true
        }

        return false
    }
}
