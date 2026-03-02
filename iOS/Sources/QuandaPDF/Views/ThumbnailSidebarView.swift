import SwiftUI
import PDFKit

struct ThumbnailSidebarView: View {
    @EnvironmentObject var documentVM: DocumentViewModel
    @Environment(\.horizontalSizeClass) var horizontalSizeClass

    private let thumbnailSize = CGSize(width: 80, height: 110)
    private let gridSpacing: CGFloat = 12

    var body: some View {
        Group {
            if horizontalSizeClass == .regular {
                sidebarLayout
            } else {
                gridLayout
            }
        }
    }

    // MARK: - Sidebar Layout (iPad)

    private var sidebarLayout: some View {
        ScrollViewReader { proxy in
            ScrollView {
                LazyVStack(spacing: gridSpacing) {
                    ForEach(0..<documentVM.totalPages, id: \.self) { index in
                        thumbnailCell(index: index)
                            .id(index)
                    }
                }
                .padding(.vertical, 8)
            }
            .onChange(of: documentVM.currentPageIndex) { _, newValue in
                withAnimation {
                    proxy.scrollTo(newValue, anchor: .center)
                }
            }
        }
    }

    // MARK: - Grid Layout (iPhone)

    private var gridLayout: some View {
        ScrollViewReader { proxy in
            ScrollView {
                LazyVGrid(
                    columns: [
                        GridItem(.adaptive(minimum: thumbnailSize.width + 20), spacing: gridSpacing)
                    ],
                    spacing: gridSpacing
                ) {
                    ForEach(0..<documentVM.totalPages, id: \.self) { index in
                        thumbnailCell(index: index)
                            .id(index)
                    }
                }
                .padding()
            }
            .onAppear {
                proxy.scrollTo(documentVM.currentPageIndex, anchor: .center)
            }
        }
    }

    // MARK: - Thumbnail Cell

    private func thumbnailCell(index: Int) -> some View {
        Button(action: {
            documentVM.goToPage(index)
            if horizontalSizeClass != .regular {
                documentVM.showThumbnails = false
            }
        }) {
            VStack(spacing: 4) {
                thumbnailImage(for: index)
                    .frame(width: thumbnailSize.width, height: thumbnailSize.height)
                    .background(Color.white)
                    .cornerRadius(6)
                    .shadow(
                        color: documentVM.currentPageIndex == index
                            ? Color.accentColor.opacity(0.4)
                            : Color.black.opacity(0.1),
                        radius: documentVM.currentPageIndex == index ? 4 : 2,
                        x: 0,
                        y: 1
                    )
                    .overlay(
                        RoundedRectangle(cornerRadius: 6)
                            .stroke(
                                documentVM.currentPageIndex == index
                                    ? Color.accentColor
                                    : Color.clear,
                                lineWidth: 2.5
                            )
                    )

                Text("\(index + 1)")
                    .font(.caption2)
                    .foregroundColor(
                        documentVM.currentPageIndex == index
                            ? .accentColor
                            : .secondary
                    )
                    .fontWeight(
                        documentVM.currentPageIndex == index
                            ? .bold
                            : .regular
                    )
            }
        }
    }

    // MARK: - Thumbnail Image

    private func thumbnailImage(for index: Int) -> some View {
        Group {
            if let page = documentVM.pdfDocument?.page(at: index) {
                let thumbnail = page.thumbnail(
                    of: CGSize(
                        width: thumbnailSize.width * 2,
                        height: thumbnailSize.height * 2
                    ),
                    for: .mediaBox
                )
                Image(uiImage: thumbnail)
                    .resizable()
                    .aspectRatio(contentMode: .fit)
            } else {
                RoundedRectangle(cornerRadius: 4)
                    .fill(Color.secondary.opacity(0.1))
                    .overlay(
                        ProgressView()
                    )
            }
        }
    }
}

struct ThumbnailSidebarView_Previews: PreviewProvider {
    static var previews: some View {
        ThumbnailSidebarView()
            .environmentObject(DocumentViewModel())
    }
}
