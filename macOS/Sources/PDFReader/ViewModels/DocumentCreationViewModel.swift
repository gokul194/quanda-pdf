import PDFKit
import SwiftUI

class DocumentCreationViewModel: ObservableObject {
    @Published var pages: [PDFPageContent] = []
    @Published var selectedPageIndex: Int = 0
    @Published var defaultPageSize: PageSize = .a4
    @Published var documentTitle: String = "Untitled"

    init() {
        addPage(template: .blank, size: .a4)
    }

    // MARK: - Page Management

    func addPage(template: PageTemplate, size: PageSize, customWidth: CGFloat? = nil, customHeight: CGFloat? = nil) {
        var page = PDFPageContent(template: template, pageSize: size)
        page.customWidth = customWidth
        page.customHeight = customHeight
        pages.append(page)
        selectedPageIndex = pages.count - 1
    }

    func addPageFromImage(imageData: Data) {
        guard let nsImage = NSImage(data: imageData) else { return }
        let size = nsImage.size
        var page = PDFPageContent(template: .blank, pageSize: .custom)
        page.customWidth = size.width
        page.customHeight = size.height
        page.imageBlocks.append(ImageBlock(
            imageData: imageData,
            position: .zero,
            size: size
        ))
        pages.append(page)
        selectedPageIndex = pages.count - 1
    }

    func deletePage(at index: Int) {
        guard pages.count > 1, index >= 0, index < pages.count else { return }
        pages.remove(at: index)
        if selectedPageIndex >= pages.count {
            selectedPageIndex = pages.count - 1
        }
    }

    func movePage(from source: IndexSet, to destination: Int) {
        pages.move(fromOffsets: source, toOffset: destination)
    }

    // MARK: - Text Blocks

    func addTextBlock(text: String, fontSize: CGFloat = 14) {
        guard selectedPageIndex < pages.count else { return }
        let pageSize = pages[selectedPageIndex].effectiveSize
        let block = TextBlock(
            text: text,
            position: CGPoint(x: 50, y: 50 + CGFloat(pages[selectedPageIndex].textBlocks.count) * 120),
            size: CGSize(width: pageSize.width - 100, height: 100),
            fontSize: fontSize
        )
        pages[selectedPageIndex].textBlocks.append(block)
    }

    func updateTextBlock(blockId: UUID, text: String) {
        guard selectedPageIndex < pages.count else { return }
        if let idx = pages[selectedPageIndex].textBlocks.firstIndex(where: { $0.id == blockId }) {
            pages[selectedPageIndex].textBlocks[idx].text = text
        }
    }

    func removeTextBlock(blockId: UUID) {
        guard selectedPageIndex < pages.count else { return }
        pages[selectedPageIndex].textBlocks.removeAll { $0.id == blockId }
    }

    // MARK: - Image Blocks

    func addImageFromFile() {
        let panel = NSOpenPanel()
        panel.allowedContentTypes = [.png, .jpeg, .tiff, .bmp]
        panel.allowsMultipleSelection = false
        guard panel.runModal() == .OK,
              let url = panel.url,
              let data = try? Data(contentsOf: url),
              let image = NSImage(data: data)
        else { return }

        guard selectedPageIndex < pages.count else { return }
        let pageSize = pages[selectedPageIndex].effectiveSize
        let aspectRatio = image.size.width / image.size.height
        let maxWidth = min(image.size.width, pageSize.width - 100)
        let fitHeight = maxWidth / aspectRatio

        let block = ImageBlock(
            imageData: data,
            position: CGPoint(x: 50, y: 50 + CGFloat(pages[selectedPageIndex].imageBlocks.count) * (fitHeight + 20)),
            size: CGSize(width: maxWidth, height: fitHeight)
        )
        pages[selectedPageIndex].imageBlocks.append(block)
    }

    func removeImageBlock(blockId: UUID) {
        guard selectedPageIndex < pages.count else { return }
        pages[selectedPageIndex].imageBlocks.removeAll { $0.id == blockId }
    }

    // MARK: - PDF Generation

    func generatePDF() -> PDFDocument? {
        guard !pages.isEmpty else { return nil }
        return try? PDFCreationService.createDocument(from: pages)
    }

    func savePDF() -> URL? {
        guard let document = generatePDF() else { return nil }
        let panel = NSSavePanel()
        panel.allowedContentTypes = [.pdf]
        panel.nameFieldStringValue = "\(documentTitle).pdf"
        guard panel.runModal() == .OK, let url = panel.url else { return nil }
        document.write(to: url)
        return url
    }

    func reset() {
        pages = []
        selectedPageIndex = 0
        documentTitle = "Untitled"
        addPage(template: .blank, size: defaultPageSize)
    }
}
