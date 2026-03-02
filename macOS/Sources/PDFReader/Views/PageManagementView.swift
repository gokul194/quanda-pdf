import SwiftUI
import PDFKit
import UniformTypeIdentifiers

struct PageManagementView: View {
    @ObservedObject var documentVM: DocumentViewModel
    @Environment(\.dismiss) private var dismiss

    var body: some View {
        VStack(spacing: 0) {
            HStack {
                Text("Page Management")
                    .font(.title2)
                    .fontWeight(.semibold)
                Spacer()
                Button("Done") { dismiss() }
            }
            .padding()

            Divider()

            HStack(spacing: 0) {
                actionButtons
                    .frame(width: 200)
                    .padding()

                Divider()

                pageList
            }
        }
        .frame(minWidth: 600, minHeight: 400)
    }

    private var actionButtons: some View {
        VStack(spacing: 10) {
            Text("Actions")
                .font(.headline)
                .frame(maxWidth: .infinity, alignment: .leading)

            Group {
                Button(action: rotateCurrent) {
                    Label("Rotate 90\u{00B0}", systemImage: "rotate.right")
                        .frame(maxWidth: .infinity, alignment: .leading)
                }

                Button(action: deleteCurrentPage) {
                    Label("Delete Page", systemImage: "trash")
                        .frame(maxWidth: .infinity, alignment: .leading)
                }
                .disabled(totalPages <= 1)

                Divider()

                Button(action: insertBlankPage) {
                    Label("Insert Blank Page", systemImage: "doc.badge.plus")
                        .frame(maxWidth: .infinity, alignment: .leading)
                }

                Button(action: insertFromFile) {
                    Label("Insert from File...", systemImage: "doc.on.doc")
                        .frame(maxWidth: .infinity, alignment: .leading)
                }

                Divider()

                Button(action: extractCurrentPage) {
                    Label("Extract Page", systemImage: "arrow.up.doc")
                        .frame(maxWidth: .infinity, alignment: .leading)
                }

                Button(action: splitDocument) {
                    Label("Split Document...", systemImage: "scissors")
                        .frame(maxWidth: .infinity, alignment: .leading)
                }

                Button(action: mergeDocument) {
                    Label("Merge PDF...", systemImage: "arrow.triangle.merge")
                        .frame(maxWidth: .infinity, alignment: .leading)
                }
            }
            .buttonStyle(.bordered)
            .controlSize(.small)

            Spacer()
        }
    }

    private var pageList: some View {
        ScrollView {
            LazyVGrid(columns: [GridItem(.adaptive(minimum: 100))], spacing: 12) {
                ForEach(0..<totalPages, id: \.self) { index in
                    pageCard(index: index)
                }
            }
            .padding()
        }
    }

    private func pageCard(index: Int) -> some View {
        VStack(spacing: 4) {
            if let page = documentVM.pdfDocument?.page(at: index) {
                let thumb = page.thumbnail(of: CGSize(width: 80, height: 110), for: .mediaBox)
                Image(nsImage: thumb)
                    .resizable()
                    .aspectRatio(contentMode: .fit)
                    .frame(height: 110)
                    .border(index == documentVM.currentPageIndex ? Color.accentColor : Color.clear, width: 2)
            }
            Text("Page \(index + 1)")
                .font(.caption)
                .foregroundStyle(index == documentVM.currentPageIndex ? .primary : .secondary)
        }
        .onTapGesture {
            documentVM.goToPage(index)
        }
    }

    private var totalPages: Int {
        documentVM.pdfDocument?.pageCount ?? 0
    }

    // MARK: - Actions

    private func rotateCurrent() {
        guard let page = documentVM.pdfDocument?.page(at: documentVM.currentPageIndex) else { return }
        page.rotation = (page.rotation + 90) % 360
        documentVM.pdfView?.layoutDocumentView()
    }

    private func deleteCurrentPage() {
        guard let doc = documentVM.pdfDocument, doc.pageCount > 1 else { return }
        doc.removePage(at: documentVM.currentPageIndex)
        documentVM.totalPages = doc.pageCount
        if documentVM.currentPageIndex >= doc.pageCount {
            documentVM.currentPageIndex = doc.pageCount - 1
        }
        documentVM.pdfView?.layoutDocumentView()
    }

    private func insertBlankPage() {
        guard let doc = documentVM.pdfDocument else { return }
        let currentPage = doc.page(at: documentVM.currentPageIndex)
        let size = currentPage?.bounds(for: .mediaBox).size ?? CGSize(width: 612, height: 792)

        if let blankPage = try? PDFCreationService.createBlankPage(size: size, template: .blank) {
            doc.insert(blankPage, at: documentVM.currentPageIndex + 1)
            documentVM.totalPages = doc.pageCount
            documentVM.pdfView?.layoutDocumentView()
        }
    }

    private func insertFromFile() {
        let panel = NSOpenPanel()
        panel.allowedContentTypes = [.pdf]
        guard panel.runModal() == .OK,
              let url = panel.url,
              let otherDoc = PDFDocument(url: url),
              let doc = documentVM.pdfDocument
        else { return }

        for i in 0..<otherDoc.pageCount {
            if let page = otherDoc.page(at: i) {
                doc.insert(page, at: documentVM.currentPageIndex + 1 + i)
            }
        }
        documentVM.totalPages = doc.pageCount
        documentVM.pdfView?.layoutDocumentView()
    }

    private func extractCurrentPage() {
        guard let page = documentVM.pdfDocument?.page(at: documentVM.currentPageIndex) else { return }
        let newDoc = PDFDocument()
        newDoc.insert(page, at: 0)

        let panel = NSSavePanel()
        panel.allowedContentTypes = [.pdf]
        panel.nameFieldStringValue = "page_\(documentVM.currentPageIndex + 1).pdf"
        guard panel.runModal() == .OK, let url = panel.url else { return }
        newDoc.write(to: url)
    }

    private func splitDocument() {
        guard let doc = documentVM.pdfDocument, doc.pageCount > 1 else { return }

        let panel = NSOpenPanel()
        panel.canChooseFiles = false
        panel.canChooseDirectories = true
        panel.canCreateDirectories = true
        panel.prompt = "Split Here"
        guard panel.runModal() == .OK, let dir = panel.url else { return }

        for i in 0..<doc.pageCount {
            guard let page = doc.page(at: i) else { continue }
            let singleDoc = PDFDocument()
            singleDoc.insert(page, at: 0)
            let fileURL = dir.appendingPathComponent("page_\(i + 1).pdf")
            singleDoc.write(to: fileURL)
        }
    }

    private func mergeDocument() {
        let panel = NSOpenPanel()
        panel.allowedContentTypes = [.pdf]
        panel.allowsMultipleSelection = true
        guard panel.runModal() == .OK, !panel.urls.isEmpty,
              let doc = documentVM.pdfDocument
        else { return }

        for url in panel.urls {
            guard let otherDoc = PDFDocument(url: url) else { continue }
            for i in 0..<otherDoc.pageCount {
                if let page = otherDoc.page(at: i) {
                    doc.insert(page, at: doc.pageCount)
                }
            }
        }
        documentVM.totalPages = doc.pageCount
        documentVM.pdfView?.layoutDocumentView()
    }
}
