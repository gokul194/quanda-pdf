import SwiftUI
import PDFKit

struct PageManagementView: View {
    @EnvironmentObject var documentVM: DocumentViewModel
    @Environment(\.dismiss) var dismiss

    @State private var selectedPages: Set<Int> = []
    @State private var isEditMode: EditMode = .inactive
    @State private var showInsertOptions = false
    @State private var showDeleteConfirmation = false
    @State private var pageToDelete: Int?
    @State private var showRotateOptions = false
    @State private var pageToRotate: Int?

    var body: some View {
        NavigationStack {
            VStack(spacing: 0) {
                // Action bar
                if !selectedPages.isEmpty {
                    selectedPagesActionBar
                }

                // Page grid
                ScrollView {
                    pageGrid
                }
            }
            .navigationTitle("Page Management")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .topBarLeading) {
                    Button("Done") { dismiss() }
                }

                ToolbarItem(placement: .topBarTrailing) {
                    Menu {
                        Button(action: { showInsertOptions = true }) {
                            Label("Insert Blank Page", systemImage: "plus.rectangle")
                        }

                        if documentVM.totalPages > 1 {
                            Button(role: .destructive, action: {
                                showDeleteConfirmation = true
                            }) {
                                Label("Delete Selected Pages", systemImage: "trash")
                            }
                            .disabled(selectedPages.isEmpty)
                        }
                    } label: {
                        Image(systemName: "ellipsis.circle")
                    }
                }
            }
            .environment(\.editMode, $isEditMode)
            .confirmationDialog("Insert Blank Page", isPresented: $showInsertOptions) {
                Button("At Beginning") {
                    documentVM.insertBlankPage(at: 0)
                }
                Button("After Current Page") {
                    documentVM.insertBlankPage(at: documentVM.currentPageIndex + 1)
                }
                Button("At End") {
                    documentVM.insertBlankPage(at: documentVM.totalPages)
                }
                Button("Cancel", role: .cancel) {}
            }
            .confirmationDialog("Delete Pages", isPresented: $showDeleteConfirmation) {
                if let page = pageToDelete {
                    Button("Delete Page \(page + 1)", role: .destructive) {
                        documentVM.deletePage(at: page)
                        pageToDelete = nil
                    }
                } else if !selectedPages.isEmpty {
                    Button("Delete \(selectedPages.count) Page(s)", role: .destructive) {
                        let sorted = selectedPages.sorted(by: >)
                        for page in sorted {
                            if documentVM.totalPages > 1 {
                                documentVM.deletePage(at: page)
                            }
                        }
                        selectedPages.removeAll()
                    }
                }
                Button("Cancel", role: .cancel) {
                    pageToDelete = nil
                }
            }
            .confirmationDialog("Rotate Page", isPresented: $showRotateOptions) {
                if let page = pageToRotate {
                    Button("Rotate 90\u{00B0} Right") {
                        documentVM.rotatePage(at: page, by: 90)
                    }
                    Button("Rotate 90\u{00B0} Left") {
                        documentVM.rotatePage(at: page, by: -90)
                    }
                    Button("Rotate 180\u{00B0}") {
                        documentVM.rotatePage(at: page, by: 180)
                    }
                }
                Button("Cancel", role: .cancel) {
                    pageToRotate = nil
                }
            }
        }
    }

    // MARK: - Selected Pages Action Bar

    private var selectedPagesActionBar: some View {
        HStack(spacing: 16) {
            Text("\(selectedPages.count) selected")
                .font(.subheadline.weight(.medium))

            Spacer()

            Button(action: {
                selectedPages.removeAll()
            }) {
                Text("Deselect All")
                    .font(.caption.weight(.medium))
            }
        }
        .padding(.horizontal)
        .padding(.vertical, 8)
        .background(.ultraThinMaterial)
    }

    // MARK: - Page Grid

    private var pageGrid: some View {
        LazyVGrid(
            columns: [
                GridItem(.adaptive(minimum: 100), spacing: 16)
            ],
            spacing: 16
        ) {
            ForEach(0..<documentVM.totalPages, id: \.self) { index in
                pageCell(index: index)
            }
        }
        .padding()
    }

    // MARK: - Page Cell

    private func pageCell(index: Int) -> some View {
        VStack(spacing: 6) {
            ZStack(alignment: .topTrailing) {
                thumbnailView(for: index)
                    .frame(width: 90, height: 120)
                    .background(Color.white)
                    .cornerRadius(6)
                    .shadow(color: .black.opacity(0.1), radius: 2, x: 0, y: 1)
                    .overlay(
                        RoundedRectangle(cornerRadius: 6)
                            .stroke(
                                selectedPages.contains(index)
                                    ? Color.accentColor
                                    : (documentVM.currentPageIndex == index ? Color.blue.opacity(0.5) : Color.clear),
                                lineWidth: selectedPages.contains(index) ? 3 : 2
                            )
                    )
                    .onTapGesture {
                        if selectedPages.contains(index) {
                            selectedPages.remove(index)
                        } else {
                            selectedPages.insert(index)
                        }
                    }

                if selectedPages.contains(index) {
                    Image(systemName: "checkmark.circle.fill")
                        .foregroundColor(.accentColor)
                        .background(Circle().fill(Color.white))
                        .offset(x: 4, y: -4)
                }
            }

            Text("Page \(index + 1)")
                .font(.caption2)
                .foregroundColor(.primary)

            // Action buttons
            HStack(spacing: 8) {
                Button(action: {
                    pageToRotate = index
                    showRotateOptions = true
                }) {
                    Image(systemName: "rotate.right")
                        .font(.system(size: 12))
                        .foregroundColor(.accentColor)
                }

                Button(action: {
                    documentVM.duplicatePage(at: index)
                }) {
                    Image(systemName: "doc.on.doc")
                        .font(.system(size: 12))
                        .foregroundColor(.accentColor)
                }

                if documentVM.totalPages > 1 {
                    Button(action: {
                        pageToDelete = index
                        showDeleteConfirmation = true
                    }) {
                        Image(systemName: "trash")
                            .font(.system(size: 12))
                            .foregroundColor(.red)
                    }
                }
            }
        }
    }

    // MARK: - Thumbnail

    private func thumbnailView(for index: Int) -> some View {
        Group {
            if let page = documentVM.pdfDocument?.page(at: index) {
                let thumbnail = page.thumbnail(of: CGSize(width: 180, height: 240), for: .mediaBox)
                Image(uiImage: thumbnail)
                    .resizable()
                    .aspectRatio(contentMode: .fit)
            } else {
                Color.secondary.opacity(0.1)
                    .overlay(
                        Text("\(index + 1)")
                            .font(.title3)
                            .foregroundColor(.secondary)
                    )
            }
        }
    }
}

struct PageManagementView_Previews: PreviewProvider {
    static var previews: some View {
        PageManagementView()
            .environmentObject(DocumentViewModel())
    }
}
