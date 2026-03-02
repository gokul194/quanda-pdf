import SwiftUI

enum SidebarTab: String, CaseIterable, Identifiable {
    case thumbnails
    case bookmarks

    var id: String { rawValue }

    var label: String {
        switch self {
        case .thumbnails: "Pages"
        case .bookmarks: "Bookmarks"
        }
    }

    var systemImage: String {
        switch self {
        case .thumbnails: "square.grid.2x2"
        case .bookmarks: "bookmark"
        }
    }
}

struct SidebarView: View {
    @ObservedObject var documentViewModel: DocumentViewModel
    @ObservedObject var bookmarkViewModel: BookmarkViewModel
    @State private var selectedTab: SidebarTab = .thumbnails

    var body: some View {
        VStack(spacing: 0) {
            Picker("", selection: $selectedTab) {
                ForEach(SidebarTab.allCases) { tab in
                    Label(tab.label, systemImage: tab.systemImage)
                        .tag(tab)
                }
            }
            .pickerStyle(.segmented)
            .padding(8)

            Divider()

            switch selectedTab {
            case .thumbnails:
                ThumbnailSidebarView(viewModel: documentViewModel)
            case .bookmarks:
                BookmarkListView(
                    bookmarkViewModel: bookmarkViewModel,
                    documentViewModel: documentViewModel
                )
            }
        }
        .frame(minWidth: 160, idealWidth: 200)
    }
}
