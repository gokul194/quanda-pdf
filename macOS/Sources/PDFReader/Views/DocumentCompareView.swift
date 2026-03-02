import SwiftUI
import PDFKit

struct DocumentCompareView: View {
    @ObservedObject var documentVM: DocumentViewModel
    @Environment(\.dismiss) private var dismiss

    @State private var compareDocument: PDFDocument?
    @State private var compareFileName: String = ""
    @State private var currentCompareIndex: Int = 0

    var body: some View {
        VStack(spacing: 0) {
            HStack {
                Text("Compare Documents")
                    .font(.title2)
                    .fontWeight(.semibold)
                Spacer()
                Button("Done") { dismiss() }
            }
            .padding()

            Divider()

            if compareDocument != nil {
                compareContent
            } else {
                selectFileView
            }
        }
        .frame(minWidth: 900, minHeight: 600)
    }

    private var selectFileView: some View {
        VStack(spacing: 20) {
            Spacer()
            Image(systemName: "doc.on.doc")
                .font(.system(size: 48))
                .foregroundStyle(.secondary)

            Text("Select a PDF to compare with the current document")
                .foregroundStyle(.secondary)

            Button("Choose PDF...") {
                let panel = NSOpenPanel()
                panel.allowedContentTypes = [.pdf]
                if panel.runModal() == .OK, let url = panel.url {
                    compareDocument = PDFDocument(url: url)
                    compareFileName = url.lastPathComponent
                }
            }
            .buttonStyle(.borderedProminent)
            .controlSize(.large)
            Spacer()
        }
    }

    private var compareContent: some View {
        VStack(spacing: 0) {
            HStack {
                Text(documentVM.fileName)
                    .font(.headline)
                    .frame(maxWidth: .infinity)
                Text("vs")
                    .foregroundStyle(.secondary)
                Text(compareFileName)
                    .font(.headline)
                    .frame(maxWidth: .infinity)
            }
            .padding(8)
            .background(.bar)

            Divider()

            HStack(spacing: 0) {
                pagePreview(
                    document: documentVM.pdfDocument,
                    pageIndex: currentCompareIndex,
                    label: "Original"
                )

                Divider()

                pagePreview(
                    document: compareDocument,
                    pageIndex: currentCompareIndex,
                    label: "Compare"
                )
            }

            Divider()

            HStack {
                Button(action: { currentCompareIndex = max(0, currentCompareIndex - 1) }) {
                    Image(systemName: "chevron.left")
                }
                .disabled(currentCompareIndex <= 0)

                Text("Page \(currentCompareIndex + 1) of \(maxPages)")
                    .monospacedDigit()

                Button(action: { currentCompareIndex = min(maxPages - 1, currentCompareIndex + 1) }) {
                    Image(systemName: "chevron.right")
                }
                .disabled(currentCompareIndex >= maxPages - 1)

                Spacer()

                Button("Choose Different File...") {
                    compareDocument = nil
                    compareFileName = ""
                    currentCompareIndex = 0
                }
                .buttonStyle(.bordered)
            }
            .padding(8)
        }
    }

    private func pagePreview(document: PDFDocument?, pageIndex: Int, label: String) -> some View {
        VStack {
            if let doc = document, pageIndex < doc.pageCount,
               let page = doc.page(at: pageIndex) {
                let thumb = page.thumbnail(of: CGSize(width: 400, height: 550), for: .mediaBox)
                Image(nsImage: thumb)
                    .resizable()
                    .aspectRatio(contentMode: .fit)
            } else {
                VStack {
                    Image(systemName: "doc.questionmark")
                        .font(.title)
                        .foregroundStyle(.secondary)
                    Text("No page at this index")
                        .font(.caption)
                        .foregroundStyle(.secondary)
                }
                .frame(maxWidth: .infinity, maxHeight: .infinity)
            }
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
    }

    private var maxPages: Int {
        max(
            documentVM.pdfDocument?.pageCount ?? 0,
            compareDocument?.pageCount ?? 0
        )
    }
}
