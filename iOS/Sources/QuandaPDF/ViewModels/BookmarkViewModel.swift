import SwiftUI
import PDFKit

@MainActor
class BookmarkViewModel: ObservableObject {
    @Published var bookmarkStore: BookmarkStore
    @Published var showRenameAlert: Bool = false
    @Published var renameText: String = ""
    @Published var selectedBookmarkID: UUID?
    @Published var editingNote: String = ""
    @Published var showNoteEditor: Bool = false

    init() {
        self.bookmarkStore = BookmarkStore.load()
    }

    func bookmarks(for documentID: String) -> [Bookmark] {
        bookmarkStore.getBookmarks(forDocument: documentID)
    }

    func isBookmarked(pageIndex: Int, documentID: String) -> Bool {
        bookmarkStore.isBookmarked(pageIndex: pageIndex, forDocument: documentID)
    }

    func toggleBookmark(pageIndex: Int, documentID: String) {
        if isBookmarked(pageIndex: pageIndex, documentID: documentID) {
            removeBookmark(at: pageIndex, documentID: documentID)
        } else {
            addBookmark(pageIndex: pageIndex, documentID: documentID)
        }
    }

    func addBookmark(pageIndex: Int, documentID: String, label: String = "") {
        let bookmark = Bookmark(pageIndex: pageIndex, label: label)
        bookmarkStore.addBookmark(bookmark, forDocument: documentID)
        bookmarkStore.save()
    }

    func removeBookmark(at pageIndex: Int, documentID: String) {
        bookmarkStore.removeBookmark(at: pageIndex, forDocument: documentID)
        bookmarkStore.save()
    }

    func removeBookmark(withID id: UUID, documentID: String) {
        bookmarkStore.removeBookmark(withID: id, forDocument: documentID)
        bookmarkStore.save()
    }

    func updateNote(bookmarkID: UUID, documentID: String, note: String) {
        bookmarkStore.updateBookmarkNote(withID: bookmarkID, forDocument: documentID, note: note)
        bookmarkStore.save()
    }

    func startEditingNote(bookmark: Bookmark, documentID: String) {
        selectedBookmarkID = bookmark.id
        editingNote = bookmark.note
        showNoteEditor = true
    }

    func saveEditingNote(documentID: String) {
        guard let id = selectedBookmarkID else { return }
        updateNote(bookmarkID: id, documentID: documentID, note: editingNote)
        showNoteEditor = false
        selectedBookmarkID = nil
        editingNote = ""
    }
}
