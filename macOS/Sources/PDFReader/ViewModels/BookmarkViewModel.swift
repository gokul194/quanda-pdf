import Foundation
import Combine

class BookmarkViewModel: ObservableObject {
    @Published var bookmarks: [Bookmark] = []

    private var fileKey: String = ""

    func loadBookmarks(for fileURL: URL?) {
        guard let url = fileURL else {
            bookmarks = []
            return
        }
        fileKey = "bookmarks_\(url.absoluteString)"
        if let data = UserDefaults.standard.data(forKey: fileKey),
           let saved = try? JSONDecoder().decode([Bookmark].self, from: data) {
            bookmarks = saved
        } else {
            bookmarks = []
        }
    }

    func addBookmark(pageIndex: Int, label: String = "") {
        guard !bookmarks.contains(where: { $0.pageIndex == pageIndex }) else { return }
        let bookmark = Bookmark(pageIndex: pageIndex, label: label)
        bookmarks.append(bookmark)
        bookmarks.sort { $0.pageIndex < $1.pageIndex }
        save()
    }

    func removeBookmark(_ bookmark: Bookmark) {
        bookmarks.removeAll { $0.id == bookmark.id }
        save()
    }

    func removeBookmark(at pageIndex: Int) {
        bookmarks.removeAll { $0.pageIndex == pageIndex }
        save()
    }

    func isBookmarked(pageIndex: Int) -> Bool {
        bookmarks.contains { $0.pageIndex == pageIndex }
    }

    func toggleBookmark(pageIndex: Int) {
        if isBookmarked(pageIndex: pageIndex) {
            removeBookmark(at: pageIndex)
        } else {
            addBookmark(pageIndex: pageIndex)
        }
    }

    private func save() {
        guard !fileKey.isEmpty,
              let data = try? JSONEncoder().encode(bookmarks) else { return }
        UserDefaults.standard.set(data, forKey: fileKey)
    }
}
