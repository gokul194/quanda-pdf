import SwiftUI
import PDFKit
import UniformTypeIdentifiers

struct ExportView: View {
    @ObservedObject var viewModel: DocumentViewModel
    @Environment(\.dismiss) private var dismiss

    var body: some View {
        VStack(spacing: 20) {
            Text("Export Options")
                .font(.title2)
                .fontWeight(.semibold)

            VStack(spacing: 12) {
                Button {
                    exportAnnotatedPDF()
                } label: {
                    Label("Save Annotated PDF", systemImage: "doc.badge.arrow.up")
                        .frame(maxWidth: .infinity)
                }
                .buttonStyle(.borderedProminent)
                .controlSize(.large)

                Button {
                    exportCurrentPageAsImage()
                } label: {
                    Label("Export Current Page as PNG", systemImage: "photo")
                        .frame(maxWidth: .infinity)
                }
                .buttonStyle(.bordered)
                .controlSize(.large)

                Button {
                    exportAllPagesAsImages()
                } label: {
                    Label("Export All Pages as PNG", systemImage: "photo.on.rectangle")
                        .frame(maxWidth: .infinity)
                }
                .buttonStyle(.bordered)
                .controlSize(.large)
            }

            Button("Cancel") {
                dismiss()
            }
            .buttonStyle(.plain)
        }
        .padding(24)
        .frame(width: 320)
    }

    private func exportAnnotatedPDF() {
        guard let document = viewModel.pdfDocument else { return }
        let panel = NSSavePanel()
        panel.allowedContentTypes = [.pdf]
        panel.nameFieldStringValue = viewModel.fileName.replacingOccurrences(
            of: ".pdf", with: "_annotated.pdf"
        )

        guard panel.runModal() == .OK, let url = panel.url else { return }
        document.write(to: url)
        dismiss()
    }

    private func exportCurrentPageAsImage() {
        guard let page = viewModel.pdfDocument?.page(at: viewModel.currentPageIndex) else { return }
        let panel = NSSavePanel()
        panel.allowedContentTypes = [.png]
        panel.nameFieldStringValue = "page_\(viewModel.currentPageIndex + 1).png"

        guard panel.runModal() == .OK, let url = panel.url else { return }
        savePageAsImage(page, to: url)
        dismiss()
    }

    private func exportAllPagesAsImages() {
        guard let document = viewModel.pdfDocument else { return }
        let panel = NSOpenPanel()
        panel.canChooseFiles = false
        panel.canChooseDirectories = true
        panel.canCreateDirectories = true
        panel.prompt = "Export Here"

        guard panel.runModal() == .OK, let directory = panel.url else { return }

        for i in 0..<document.pageCount {
            guard let page = document.page(at: i) else { continue }
            let fileURL = directory.appendingPathComponent("page_\(i + 1).png")
            savePageAsImage(page, to: fileURL)
        }
        dismiss()
    }

    private func savePageAsImage(_ page: PDFPage, to url: URL) {
        let pageRect = page.bounds(for: .mediaBox)
        let scale: CGFloat = 2.0
        let size = CGSize(width: pageRect.width * scale, height: pageRect.height * scale)

        let image = page.thumbnail(of: size, for: .mediaBox)

        guard let tiffData = image.tiffRepresentation,
              let bitmap = NSBitmapImageRep(data: tiffData),
              let pngData = bitmap.representation(using: .png, properties: [:]) else { return }

        try? pngData.write(to: url)
    }
}
