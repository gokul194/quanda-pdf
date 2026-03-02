import Foundation
import PDFKit

struct Bookmark: Identifiable, Codable, Equatable {
    let id: UUID
    let pageIndex: Int
    let label: String
    let dateCreated: Date
    var note: String

    init(id: UUID = UUID(), pageIndex: Int, label: String = "", dateCreated: Date = Date(), note: String = "") {
        self.id = id
        self.pageIndex = pageIndex
        self.label = label.isEmpty ? "Page \(pageIndex + 1)" : label
        self.dateCreated = dateCreated
        self.note = note
    }
}

struct BookmarkStore: Codable {
    var bookmarks: [String: [Bookmark]]

    init() {
        self.bookmarks = [:]
    }

    mutating func addBookmark(_ bookmark: Bookmark, forDocument documentID: String) {
        if bookmarks[documentID] == nil {
            bookmarks[documentID] = []
        }
        if !bookmarks[documentID]!.contains(where: { $0.pageIndex == bookmark.pageIndex }) {
            bookmarks[documentID]!.append(bookmark)
            bookmarks[documentID]!.sort { $0.pageIndex < $1.pageIndex }
        }
    }

    mutating func removeBookmark(at pageIndex: Int, forDocument documentID: String) {
        bookmarks[documentID]?.removeAll { $0.pageIndex == pageIndex }
    }

    mutating func removeBookmark(withID id: UUID, forDocument documentID: String) {
        bookmarks[documentID]?.removeAll { $0.id == id }
    }

    func getBookmarks(forDocument documentID: String) -> [Bookmark] {
        return bookmarks[documentID] ?? []
    }

    func isBookmarked(pageIndex: Int, forDocument documentID: String) -> Bool {
        return bookmarks[documentID]?.contains(where: { $0.pageIndex == pageIndex }) ?? false
    }

    mutating func updateBookmarkNote(withID id: UUID, forDocument documentID: String, note: String) {
        if let index = bookmarks[documentID]?.firstIndex(where: { $0.id == id }) {
            bookmarks[documentID]![index].note = note
        }
    }

    static func load() -> BookmarkStore {
        guard let data = UserDefaults.standard.data(forKey: "QuandaPDF_Bookmarks"),
              let store = try? JSONDecoder().decode(BookmarkStore.self, from: data) else {
            return BookmarkStore()
        }
        return store
    }

    func save() {
        if let data = try? JSONEncoder().encode(self) {
            UserDefaults.standard.set(data, forKey: "QuandaPDF_Bookmarks")
        }
    }
}
