import SwiftUI

struct SearchBarView: View {
    @ObservedObject var viewModel: DocumentViewModel
    @FocusState private var isSearchFocused: Bool

    var body: some View {
        HStack(spacing: 8) {
            Image(systemName: "magnifyingglass")
                .foregroundStyle(.secondary)

            TextField("Search in PDF...", text: $viewModel.searchText)
                .textFieldStyle(.plain)
                .focused($isSearchFocused)
                .onSubmit {
                    viewModel.performSearch()
                }

            if !viewModel.searchResults.isEmpty {
                Text("\(viewModel.currentSearchIndex + 1)/\(viewModel.searchResults.count)")
                    .font(.caption)
                    .foregroundStyle(.secondary)
                    .monospacedDigit()

                Button(action: viewModel.previousSearchResult) {
                    Image(systemName: "chevron.up")
                }
                .buttonStyle(.borderless)

                Button(action: viewModel.nextSearchResult) {
                    Image(systemName: "chevron.down")
                }
                .buttonStyle(.borderless)
            }

            if viewModel.isSearching {
                ProgressView()
                    .controlSize(.small)
            }

            if !viewModel.searchText.isEmpty {
                Button {
                    viewModel.searchText = ""
                    viewModel.searchResults = []
                    viewModel.pdfView?.clearSelection()
                } label: {
                    Image(systemName: "xmark.circle.fill")
                        .foregroundStyle(.secondary)
                }
                .buttonStyle(.borderless)
            }
        }
        .padding(8)
        .background(.bar)
        .clipShape(RoundedRectangle(cornerRadius: 8))
    }
}
