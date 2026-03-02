import SwiftUI
import PDFKit

struct BookmarkListView: View {
    @EnvironmentObject var documentVM: DocumentViewModel
    @EnvironmentObject var bookmarkVM: BookmarkViewModel

    @State private var editingBookmark: Bookmark?
    @State private var editNoteText: String = ""
    @State private var showNoteEditor: Bool = false

    var body: some View {
        let bookmarks = bookmarkVM.bookmarks(for: documentVM.documentID)

        Group {
            if bookmarks.isEmpty {
                emptyState
            } else {
                bookmarkList(bookmarks)
            }
        }
    }

    // MARK: - Empty State

    private var emptyState: some View {
        VStack(spacing: 12) {
            Image(systemName: "bookmark")
                .font(.system(size: 36))
                .foregroundColor(.secondary)

            Text("No Bookmarks")
                .font(.headline)
                .foregroundColor(.secondary)

            Text("Tap the bookmark icon in the toolbar to bookmark the current page.")
                .font(.caption)
                .foregroundColor(.secondary)
                .multilineTextAlignment(.center)
                .padding(.horizontal)
        }
        .frame(maxWidth: .infinity)
        .padding(.vertical, 24)
    }

    // MARK: - Bookmark List

    private func bookmarkList(_ bookmarks: [Bookmark]) -> some View {
        ForEach(bookmarks) { bookmark in
            Button(action: {
                documentVM.goToPage(bookmark.pageIndex)
            }) {
                HStack(spacing: 12) {
                    thumbnailView(for: bookmark.pageIndex)

                    VStack(alignment: .leading, spacing: 4) {
                        Text(bookmark.label)
                            .font(.subheadline.weight(.medium))
                            .foregroundColor(.primary)

                        Text("Page \(bookmark.pageIndex + 1)")
                            .font(.caption)
                            .foregroundColor(.secondary)

                        if !bookmark.note.isEmpty {
                            Text(bookmark.note)
                                .font(.caption)
                                .foregroundColor(.secondary)
                                .lineLimit(2)
                                .italic()
                        }

                        Text(bookmark.dateCreated, style: .date)
                            .font(.caption2)
                            .foregroundColor(.tertiary)
                    }

                    Spacer()

                    Image(systemName: "bookmark.fill")
                        .foregroundColor(.accentColor)
                        .font(.caption)
                }
                .padding(.vertical, 4)
            }
            .contextMenu {
                Button(action: {
                    documentVM.goToPage(bookmark.pageIndex)
                }) {
                    Label("Go to Page", systemImage: "arrow.right")
                }

                Button(action: {
                    editingBookmark = bookmark
                    editNoteText = bookmark.note
                    showNoteEditor = true
                }) {
                    Label("Edit Note", systemImage: "pencil")
                }

                Divider()

                Button(role: .destructive, action: {
                    bookmarkVM.removeBookmark(
                        withID: bookmark.id,
                        documentID: documentVM.documentID
                    )
                }) {
                    Label("Remove Bookmark", systemImage: "trash")
                }
            }
            .swipeActions(edge: .trailing, allowsFullSwipe: true) {
                Button(role: .destructive) {
                    bookmarkVM.removeBookmark(
                        withID: bookmark.id,
                        documentID: documentVM.documentID
                    )
                } label: {
                    Label("Delete", systemImage: "trash")
                }
            }
        }
        .alert("Edit Note", isPresented: $showNoteEditor) {
            TextField("Note", text: $editNoteText)
            Button("Save") {
                if let bookmark = editingBookmark {
                    bookmarkVM.updateNote(
                        bookmarkID: bookmark.id,
                        documentID: documentVM.documentID,
                        note: editNoteText
                    )
                }
                editingBookmark = nil
                editNoteText = ""
            }
            Button("Cancel", role: .cancel) {
                editingBookmark = nil
                editNoteText = ""
            }
        }
    }

    // MARK: - Thumbnail View

    private func thumbnailView(for pageIndex: Int) -> some View {
        Group {
            if let page = documentVM.pdfDocument?.page(at: pageIndex) {
                let thumbnail = page.thumbnail(of: CGSize(width: 40, height: 52), for: .mediaBox)
                Image(uiImage: thumbnail)
                    .resizable()
                    .aspectRatio(contentMode: .fit)
                    .frame(width: 40, height: 52)
                    .background(Color.white)
                    .cornerRadius(4)
                    .shadow(color: .black.opacity(0.1), radius: 1, x: 0, y: 1)
            } else {
                RoundedRectangle(cornerRadius: 4)
                    .fill(Color.secondary.opacity(0.2))
                    .frame(width: 40, height: 52)
                    .overlay(
                        Text("\(pageIndex + 1)")
                            .font(.caption2)
                            .foregroundColor(.secondary)
                    )
            }
        }
    }
}

struct BookmarkListView_Previews: PreviewProvider {
    static var previews: some View {
        BookmarkListView()
            .environmentObject(DocumentViewModel())
            .environmentObject(BookmarkViewModel())
    }
}
