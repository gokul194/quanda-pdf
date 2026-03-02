import SwiftUI

struct BookmarkListView: View {
    @ObservedObject var bookmarkViewModel: BookmarkViewModel
    @ObservedObject var documentViewModel: DocumentViewModel

    @ViewBuilder
    var body: some View {
        if bookmarkViewModel.bookmarks.isEmpty {
                VStack(spacing: 12) {
                    Image(systemName: "bookmark")
                        .font(.title)
                        .foregroundStyle(.secondary)
                    Text("No bookmarks yet")
                        .font(.callout)
                        .foregroundStyle(.secondary)
                    Text("Press \u{2318}D to bookmark the current page")
                        .font(.caption)
                        .foregroundStyle(.tertiary)
                }
            .frame(maxWidth: .infinity, maxHeight: .infinity)
        } else {
            List {
                    ForEach(bookmarkViewModel.bookmarks) { bookmark in
                        Button {
                            documentViewModel.goToPage(bookmark.pageIndex)
                        } label: {
                            HStack {
                                Image(systemName: "bookmark.fill")
                                    .foregroundColor(.accentColor)
                                VStack(alignment: .leading, spacing: 2) {
                                    Text(bookmark.label)
                                        .font(.callout)
                                    Text("Page \(bookmark.pageIndex + 1)")
                                        .font(.caption)
                                        .foregroundStyle(.secondary)
                                }
                                Spacer()
                            }
                        }
                        .buttonStyle(.plain)
                        .contextMenu {
                            Button("Remove Bookmark", role: .destructive) {
                                bookmarkViewModel.removeBookmark(bookmark)
                            }
                        }
                    }
            }
        }
    }
}
