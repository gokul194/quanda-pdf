import SwiftUI
import PDFKit
import UniformTypeIdentifiers

struct ContentView: View {
    @EnvironmentObject var documentVM: DocumentViewModel
    @EnvironmentObject var annotationVM: AnnotationViewModel
    @EnvironmentObject var bookmarkVM: BookmarkViewModel
    @EnvironmentObject var signatureVM: SignatureViewModel

    @Environment(\.colorScheme) var colorScheme
    @Environment(\.horizontalSizeClass) var horizontalSizeClass

    @State private var showFileImporter = false
    @State private var showNewDocumentSheet = false
    @State private var columnVisibility: NavigationSplitViewVisibility = .detailOnly

    var body: some View {
        Group {
            if horizontalSizeClass == .regular {
                iPadLayout
            } else {
                iPhoneLayout
            }
        }
        .fileImporter(
            isPresented: $showFileImporter,
            allowedContentTypes: [UTType.pdf],
            allowsMultipleSelection: false
        ) { result in
            switch result {
            case .success(let urls):
                if let url = urls.first {
                    let didAccess = url.startAccessingSecurityScopedResource()
                    documentVM.openDocument(at: url)
                    if didAccess {
                        url.stopAccessingSecurityScopedResource()
                    }
                }
            case .failure(let error):
                documentVM.showToast("Error: \(error.localizedDescription)")
            }
        }
        .sheet(isPresented: $showNewDocumentSheet) {
            NewDocumentSheet(documentVM: documentVM)
        }
        .sheet(isPresented: $annotationVM.showNoteEditor) {
            NoteEditorSheet(annotationVM: annotationVM)
        }
        .sheet(isPresented: $signatureVM.isDrawingSignature) {
            SignatureCanvasSheet(signatureVM: signatureVM)
        }
        .sheet(isPresented: $signatureVM.showSaveConfirmation) {
            SaveSignatureSheet(signatureVM: signatureVM)
        }
        .sheet(isPresented: $documentVM.showExportSheet) {
            ExportView()
                .environmentObject(documentVM)
        }
        .sheet(isPresented: $documentVM.showPageManagement) {
            PageManagementView()
                .environmentObject(documentVM)
        }
        .sheet(isPresented: $documentVM.showSignatureView) {
            SignatureView()
                .environmentObject(signatureVM)
                .environmentObject(annotationVM)
        }
        .overlay(alignment: .bottom) {
            if let message = documentVM.toastMessage {
                ToastView(message: message)
                    .transition(.move(edge: .bottom).combined(with: .opacity))
                    .padding(.bottom, 80)
            }
        }
        .animation(.easeInOut(duration: 0.3), value: documentVM.toastMessage)
    }

    // MARK: - iPad Layout

    private var iPadLayout: some View {
        NavigationSplitView(columnVisibility: $columnVisibility) {
            if documentVM.isDocumentOpen {
                sidebarContent
            }
        } detail: {
            mainContent
                .toolbar {
                    toolbarContent
                }
        }
    }

    // MARK: - iPhone Layout

    private var iPhoneLayout: some View {
        NavigationStack {
            mainContent
                .toolbar {
                    toolbarContent
                }
                .sheet(isPresented: $documentVM.showThumbnails) {
                    NavigationStack {
                        ThumbnailSidebarView()
                            .environmentObject(documentVM)
                            .navigationTitle("Pages")
                            .navigationBarTitleDisplayMode(.inline)
                            .toolbar {
                                ToolbarItem(placement: .topBarTrailing) {
                                    Button("Done") {
                                        documentVM.showThumbnails = false
                                    }
                                }
                            }
                    }
                }
                .sheet(isPresented: $documentVM.showBookmarks) {
                    NavigationStack {
                        BookmarkListView()
                            .environmentObject(documentVM)
                            .environmentObject(bookmarkVM)
                            .navigationTitle("Bookmarks")
                            .navigationBarTitleDisplayMode(.inline)
                            .toolbar {
                                ToolbarItem(placement: .topBarTrailing) {
                                    Button("Done") {
                                        documentVM.showBookmarks = false
                                    }
                                }
                            }
                    }
                }
        }
    }

    // MARK: - Main Content

    private var mainContent: some View {
        ZStack {
            if documentVM.isDocumentOpen {
                VStack(spacing: 0) {
                    if documentVM.isSearching || !documentVM.searchText.isEmpty {
                        SearchBarView()
                            .environmentObject(documentVM)
                    }

                    if documentVM.showAnnotationToolbar {
                        AnnotationToolbar()
                            .environmentObject(annotationVM)
                    }

                    if signatureVM.isPlacingSignature {
                        signaturePlacementBanner
                    }

                    PDFKitView()
                        .environmentObject(documentVM)
                        .environmentObject(annotationVM)
                        .environmentObject(signatureVM)

                    bottomNavigationBar
                }
            } else {
                WelcomeView(
                    onOpenFile: { showFileImporter = true },
                    onNewDocument: { showNewDocumentSheet = true }
                )
                .environmentObject(documentVM)
            }
        }
    }

    // MARK: - Sidebar Content

    @ViewBuilder
    private var sidebarContent: some View {
        List {
            Section("Pages") {
                ThumbnailSidebarView()
                    .environmentObject(documentVM)
            }

            Section("Bookmarks") {
                BookmarkListView()
                    .environmentObject(documentVM)
                    .environmentObject(bookmarkVM)
            }
        }
        .listStyle(.sidebar)
        .navigationTitle("Document")
    }

    // MARK: - Toolbar

    @ToolbarContentBuilder
    private var toolbarContent: some ToolbarContent {
        ToolbarItem(placement: .topBarLeading) {
            Menu {
                Button(action: { showFileImporter = true }) {
                    Label("Open PDF", systemImage: "folder")
                }
                Button(action: { showNewDocumentSheet = true }) {
                    Label("New Document", systemImage: "doc.badge.plus")
                }
                if documentVM.isDocumentOpen {
                    Divider()
                    Button(action: { documentVM.saveDocument() }) {
                        Label("Save", systemImage: "square.and.arrow.down")
                    }
                    Button(action: { documentVM.showExportSheet = true }) {
                        Label("Export", systemImage: "square.and.arrow.up")
                    }
                    Divider()
                    Button(action: { documentVM.closeDocument() }) {
                        Label("Close Document", systemImage: "xmark.circle")
                    }
                }
            } label: {
                Image(systemName: "line.3.horizontal")
            }
        }

        ToolbarItem(placement: .principal) {
            Text(documentVM.documentTitle)
                .font(.headline)
                .lineLimit(1)
        }

        ToolbarItemGroup(placement: .topBarTrailing) {
            if documentVM.isDocumentOpen {
                Button(action: { toggleSearch() }) {
                    Image(systemName: "magnifyingglass")
                }

                Button(action: {
                    bookmarkVM.toggleBookmark(
                        pageIndex: documentVM.currentPageIndex,
                        documentID: documentVM.documentID
                    )
                }) {
                    Image(systemName: bookmarkVM.isBookmarked(
                        pageIndex: documentVM.currentPageIndex,
                        documentID: documentVM.documentID
                    ) ? "bookmark.fill" : "bookmark")
                }

                Menu {
                    Button(action: { documentVM.showAnnotationToolbar.toggle() }) {
                        Label(
                            documentVM.showAnnotationToolbar ? "Hide Annotations" : "Show Annotations",
                            systemImage: "pencil.tip.crop.circle"
                        )
                    }

                    Button(action: { documentVM.showSignatureView = true }) {
                        Label("Signatures", systemImage: "signature")
                    }

                    Divider()

                    if horizontalSizeClass != .regular {
                        Button(action: { documentVM.showThumbnails = true }) {
                            Label("Page Thumbnails", systemImage: "square.grid.2x2")
                        }
                        Button(action: { documentVM.showBookmarks = true }) {
                            Label("Bookmarks", systemImage: "bookmark")
                        }
                        Divider()
                    }

                    Button(action: { documentVM.showPageManagement = true }) {
                        Label("Page Management", systemImage: "doc.on.doc")
                    }

                    Divider()

                    Menu("Zoom") {
                        Button("Zoom In", action: documentVM.zoomIn)
                        Button("Zoom Out", action: documentVM.zoomOut)
                        Button("Fit to Page", action: documentVM.zoomToFit)
                        Button("Actual Size", action: documentVM.zoomToActualSize)
                    }

                    if annotationVM.undoStack.count > 0 {
                        Divider()
                        Button(action: { annotationVM.undoLastAnnotation() }) {
                            Label("Undo Annotation", systemImage: "arrow.uturn.backward")
                        }
                    }
                } label: {
                    Image(systemName: "ellipsis.circle")
                }
            }
        }
    }

    // MARK: - Bottom Navigation Bar

    private var bottomNavigationBar: some View {
        HStack {
            Button(action: documentVM.goToPreviousPage) {
                Image(systemName: "chevron.left")
                    .font(.title3)
            }
            .disabled(documentVM.currentPageIndex <= 0)

            Spacer()

            Text("Page \(documentVM.currentPageIndex + 1) of \(documentVM.totalPages)")
                .font(.subheadline)
                .monospacedDigit()

            Spacer()

            Button(action: documentVM.goToNextPage) {
                Image(systemName: "chevron.right")
                    .font(.title3)
            }
            .disabled(documentVM.currentPageIndex >= documentVM.totalPages - 1)
        }
        .padding(.horizontal, 20)
        .padding(.vertical, 10)
        .background(.ultraThinMaterial)
    }

    // MARK: - Signature Placement Banner

    private var signaturePlacementBanner: some View {
        HStack {
            Image(systemName: "hand.tap")
            Text("Tap on the page to place signature")
                .font(.subheadline)
            Spacer()
            Button("Cancel") {
                signatureVM.cancelPlacement()
            }
            .font(.subheadline.bold())
        }
        .padding(.horizontal)
        .padding(.vertical, 8)
        .background(Color.blue.opacity(0.1))
    }

    // MARK: - Helpers

    private func toggleSearch() {
        if documentVM.isSearching || !documentVM.searchText.isEmpty {
            documentVM.clearSearch()
            documentVM.isSearching = false
        } else {
            documentVM.isSearching = true
        }
    }
}

// MARK: - Toast View

struct ToastView: View {
    let message: String

    var body: some View {
        Text(message)
            .font(.subheadline)
            .foregroundColor(.white)
            .padding(.horizontal, 16)
            .padding(.vertical, 10)
            .background(
                Capsule()
                    .fill(Color.black.opacity(0.8))
            )
    }
}

// MARK: - New Document Sheet

struct NewDocumentSheet: View {
    @ObservedObject var documentVM: DocumentViewModel
    @Environment(\.dismiss) var dismiss

    @State private var selectedSize = "Letter"
    @State private var orientation = "Portrait"

    let pageSizes: [String: CGSize] = [
        "Letter": CGSize(width: 612, height: 792),
        "A4": CGSize(width: 595, height: 842),
        "Legal": CGSize(width: 612, height: 1008),
        "A3": CGSize(width: 842, height: 1190),
        "A5": CGSize(width: 420, height: 595),
    ]

    var body: some View {
        NavigationStack {
            Form {
                Section("Page Size") {
                    Picker("Size", selection: $selectedSize) {
                        ForEach(Array(pageSizes.keys.sorted()), id: \.self) { key in
                            Text(key).tag(key)
                        }
                    }
                    .pickerStyle(.menu)
                }

                Section("Orientation") {
                    Picker("Orientation", selection: $orientation) {
                        Text("Portrait").tag("Portrait")
                        Text("Landscape").tag("Landscape")
                    }
                    .pickerStyle(.segmented)
                }

                Section {
                    if let size = pageSizes[selectedSize] {
                        let displaySize = orientation == "Landscape"
                            ? CGSize(width: size.height, height: size.width)
                            : size
                        Text("Dimensions: \(Int(displaySize.width)) x \(Int(displaySize.height)) pts")
                            .font(.caption)
                            .foregroundColor(.secondary)
                    }
                }
            }
            .navigationTitle("New Document")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Cancel") { dismiss() }
                }
                ToolbarItem(placement: .confirmationAction) {
                    Button("Create") {
                        if let size = pageSizes[selectedSize] {
                            let finalSize = orientation == "Landscape"
                                ? CGSize(width: size.height, height: size.width)
                                : size
                            documentVM.createNewDocument(pageSize: finalSize)
                        }
                        dismiss()
                    }
                }
            }
        }
    }
}

// MARK: - Note Editor Sheet

struct NoteEditorSheet: View {
    @ObservedObject var annotationVM: AnnotationViewModel
    @Environment(\.dismiss) var dismiss

    var body: some View {
        NavigationStack {
            VStack {
                TextEditor(text: $annotationVM.noteText)
                    .padding()
                    .frame(minHeight: 200)
                    .overlay(
                        RoundedRectangle(cornerRadius: 8)
                            .stroke(Color.secondary.opacity(0.3), lineWidth: 1)
                            .padding()
                    )
                Spacer()
            }
            .navigationTitle("Add Note")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Cancel") {
                        annotationVM.noteText = ""
                        annotationVM.showNoteEditor = false
                        dismiss()
                    }
                }
                ToolbarItem(placement: .confirmationAction) {
                    Button("Save") {
                        annotationVM.saveNoteText()
                        dismiss()
                    }
                }
            }
        }
    }
}

// MARK: - Signature Canvas Sheet

struct SignatureCanvasSheet: View {
    @ObservedObject var signatureVM: SignatureViewModel
    @Environment(\.dismiss) var dismiss

    var body: some View {
        NavigationStack {
            SignatureCanvasView { image in
                signatureVM.completeSignatureDrawing(image: image)
                dismiss()
            }
            .navigationTitle("Draw Signature")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Cancel") {
                        signatureVM.isDrawingSignature = false
                        dismiss()
                    }
                }
            }
        }
    }
}

// MARK: - Save Signature Sheet

struct SaveSignatureSheet: View {
    @ObservedObject var signatureVM: SignatureViewModel
    @Environment(\.dismiss) var dismiss

    var body: some View {
        NavigationStack {
            Form {
                if let image = signatureVM.signatureImage {
                    Section("Preview") {
                        Image(uiImage: image)
                            .resizable()
                            .aspectRatio(contentMode: .fit)
                            .frame(height: 100)
                            .frame(maxWidth: .infinity)
                            .background(Color.white)
                            .cornerRadius(8)
                    }
                }

                Section("Name") {
                    TextField("Signature Name", text: $signatureVM.signatureName)
                }
            }
            .navigationTitle("Save Signature")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Cancel") {
                        signatureVM.showSaveConfirmation = false
                        dismiss()
                    }
                }
                ToolbarItem(placement: .confirmationAction) {
                    Button("Save & Place") {
                        signatureVM.confirmSaveSignature()
                        dismiss()
                    }
                }
            }
        }
    }
}

struct ContentView_Previews: PreviewProvider {
    static var previews: some View {
        ContentView()
            .environmentObject(DocumentViewModel())
            .environmentObject(AnnotationViewModel())
            .environmentObject(BookmarkViewModel())
            .environmentObject(SignatureViewModel())
    }
}
