import SwiftUI
import PDFKit

struct DocumentCreationView: View {
    @ObservedObject var creationVM: DocumentCreationViewModel
    var onCreated: (PDFDocument, String) -> Void
    @Environment(\.dismiss) private var dismiss

    var body: some View {
        VStack(spacing: 0) {
            headerBar
            Divider()
            HSplitView {
                pageListPanel
                    .frame(minWidth: 180, maxWidth: 250)
                pageEditorPanel
                    .frame(minWidth: 400)
            }
            Divider()
            bottomBar
        }
        .frame(minWidth: 700, minHeight: 500)
    }

    // MARK: - Header

    private var headerBar: some View {
        HStack {
            Text("Create New Document")
                .font(.title3)
                .fontWeight(.semibold)
            Spacer()
            HStack {
                Text("Title:")
                    .foregroundStyle(.secondary)
                TextField("Document title", text: $creationVM.documentTitle)
                    .textFieldStyle(.roundedBorder)
                    .frame(width: 200)
            }
        }
        .padding()
    }

    // MARK: - Page List

    private var pageListPanel: some View {
        VStack(spacing: 0) {
            HStack {
                Text("Pages")
                    .font(.headline)
                Spacer()
                Text("\(creationVM.pages.count)")
                    .foregroundStyle(.secondary)
            }
            .padding(8)

            List(selection: Binding(
                get: { creationVM.selectedPageIndex },
                set: { creationVM.selectedPageIndex = $0 }
            )) {
                ForEach(Array(creationVM.pages.enumerated()), id: \.element.id) { index, page in
                    HStack {
                        Image(systemName: page.template.systemImage)
                            .frame(width: 20)
                        VStack(alignment: .leading) {
                            Text("Page \(index + 1)")
                                .font(.callout)
                            Text("\(page.pageSize.label) - \(page.template.label)")
                                .font(.caption)
                                .foregroundStyle(.secondary)
                        }
                    }
                    .tag(index)
                    .contextMenu {
                        Button("Delete", role: .destructive) {
                            creationVM.deletePage(at: index)
                        }
                        .disabled(creationVM.pages.count <= 1)
                    }
                }
                .onMove { source, dest in
                    creationVM.movePage(from: source, to: dest)
                }
            }

            HStack {
                Button(action: { creationVM.addPage(template: .blank, size: creationVM.defaultPageSize) }) {
                    Label("Add Page", systemImage: "plus")
                }
                .buttonStyle(.borderless)
                Spacer()
            }
            .padding(8)
        }
    }

    // MARK: - Page Editor

    private var pageEditorPanel: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 16) {
                if creationVM.selectedPageIndex < creationVM.pages.count {
                    pageSettingsSection
                    Divider()
                    textBlocksSection
                    Divider()
                    imageBlocksSection
                }
            }
            .padding()
        }
    }

    private var pageSettingsSection: some View {
        VStack(alignment: .leading, spacing: 8) {
            Text("Page Settings")
                .font(.headline)

            HStack(spacing: 16) {
                VStack(alignment: .leading) {
                    Text("Size").font(.caption).foregroundStyle(.secondary)
                    Picker("", selection: $creationVM.pages[creationVM.selectedPageIndex].pageSize) {
                        ForEach(PageSize.allCases) { size in
                            Text(size.label).tag(size)
                        }
                    }
                    .frame(width: 120)
                }

                VStack(alignment: .leading) {
                    Text("Template").font(.caption).foregroundStyle(.secondary)
                    Picker("", selection: $creationVM.pages[creationVM.selectedPageIndex].template) {
                        ForEach(PageTemplate.allCases) { template in
                            Label(template.label, systemImage: template.systemImage).tag(template)
                        }
                    }
                    .frame(width: 140)
                }

                if creationVM.pages[creationVM.selectedPageIndex].pageSize == .custom {
                    VStack(alignment: .leading) {
                        Text("Width (pt)").font(.caption).foregroundStyle(.secondary)
                        TextField("612", value: $creationVM.pages[creationVM.selectedPageIndex].customWidth, formatter: NumberFormatter())
                            .textFieldStyle(.roundedBorder)
                            .frame(width: 80)
                    }
                    VStack(alignment: .leading) {
                        Text("Height (pt)").font(.caption).foregroundStyle(.secondary)
                        TextField("792", value: $creationVM.pages[creationVM.selectedPageIndex].customHeight, formatter: NumberFormatter())
                            .textFieldStyle(.roundedBorder)
                            .frame(width: 80)
                    }
                }
            }
        }
    }

    private var textBlocksSection: some View {
        VStack(alignment: .leading, spacing: 8) {
            HStack {
                Text("Text Blocks")
                    .font(.headline)
                Spacer()
                Button(action: { creationVM.addTextBlock(text: "Enter text here...") }) {
                    Label("Add Text", systemImage: "plus")
                }
                .buttonStyle(.borderless)
            }

            ForEach(Array(creationVM.pages[creationVM.selectedPageIndex].textBlocks.enumerated()), id: \.element.id) { idx, block in
                HStack {
                    TextEditor(text: Binding(
                        get: { block.text },
                        set: { creationVM.updateTextBlock(blockId: block.id, text: $0) }
                    ))
                    .frame(height: 60)
                    .border(Color.secondary.opacity(0.3))

                    Button(role: .destructive) {
                        creationVM.removeTextBlock(blockId: block.id)
                    } label: {
                        Image(systemName: "trash")
                    }
                    .buttonStyle(.borderless)
                }
            }
        }
    }

    private var imageBlocksSection: some View {
        VStack(alignment: .leading, spacing: 8) {
            HStack {
                Text("Images")
                    .font(.headline)
                Spacer()
                Button(action: { creationVM.addImageFromFile() }) {
                    Label("Add Image", systemImage: "photo.badge.plus")
                }
                .buttonStyle(.borderless)
            }

            let imageBlocks = creationVM.pages[creationVM.selectedPageIndex].imageBlocks
            ForEach(imageBlocks) { block in
                HStack {
                    if let nsImage = NSImage(data: block.imageData) {
                        Image(nsImage: nsImage)
                            .resizable()
                            .aspectRatio(contentMode: .fit)
                            .frame(height: 60)
                            .border(Color.secondary.opacity(0.3))
                    }
                    Spacer()
                    Button(role: .destructive) {
                        creationVM.removeImageBlock(blockId: block.id)
                    } label: {
                        Image(systemName: "trash")
                    }
                    .buttonStyle(.borderless)
                }
            }
        }
    }

    // MARK: - Bottom Bar

    private var bottomBar: some View {
        HStack {
            Button("Cancel") { dismiss() }
                .keyboardShortcut(.cancelAction)

            Spacer()

            Button("Save PDF...") {
                if let url = creationVM.savePDF() {
                    if let doc = PDFDocument(url: url) {
                        onCreated(doc, creationVM.documentTitle)
                    }
                    dismiss()
                }
            }
            .buttonStyle(.bordered)

            Button("Create & Open") {
                if let doc = creationVM.generatePDF() {
                    onCreated(doc, creationVM.documentTitle)
                    dismiss()
                }
            }
            .buttonStyle(.borderedProminent)
            .keyboardShortcut(.defaultAction)
        }
        .padding()
    }
}
