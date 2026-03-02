import SwiftUI

struct SearchBarView: View {
    @EnvironmentObject var documentVM: DocumentViewModel
    @FocusState private var isSearchFieldFocused: Bool

    var body: some View {
        VStack(spacing: 0) {
            HStack(spacing: 10) {
                HStack(spacing: 8) {
                    Image(systemName: "magnifyingglass")
                        .foregroundColor(.secondary)
                        .font(.subheadline)

                    TextField("Search in document...", text: $documentVM.searchText)
                        .font(.subheadline)
                        .textFieldStyle(.plain)
                        .autocorrectionDisabled()
                        .textInputAutocapitalization(.never)
                        .focused($isSearchFieldFocused)
                        .submitLabel(.search)
                        .onSubmit {
                            documentVM.performSearch()
                        }

                    if !documentVM.searchText.isEmpty {
                        Button(action: {
                            documentVM.searchText = ""
                            documentVM.clearSearch()
                        }) {
                            Image(systemName: "xmark.circle.fill")
                                .foregroundColor(.secondary)
                                .font(.subheadline)
                        }
                    }
                }
                .padding(.horizontal, 10)
                .padding(.vertical, 8)
                .background(
                    RoundedRectangle(cornerRadius: 10)
                        .fill(Color(.systemGray5))
                )

                if !documentVM.searchResults.isEmpty {
                    navigationButtons
                }

                Button("Done") {
                    documentVM.clearSearch()
                    documentVM.isSearching = false
                    isSearchFieldFocused = false
                }
                .font(.subheadline.weight(.medium))
            }
            .padding(.horizontal, 12)
            .padding(.vertical, 8)
            .background(.ultraThinMaterial)

            if !documentVM.searchResults.isEmpty {
                searchResultsInfo
            }

            Divider()
        }
        .onAppear {
            isSearchFieldFocused = true
        }
    }

    // MARK: - Navigation Buttons

    private var navigationButtons: some View {
        HStack(spacing: 4) {
            Button(action: documentVM.previousSearchResult) {
                Image(systemName: "chevron.up")
                    .font(.subheadline.weight(.medium))
                    .frame(width: 28, height: 28)
            }

            Button(action: documentVM.nextSearchResult) {
                Image(systemName: "chevron.down")
                    .font(.subheadline.weight(.medium))
                    .frame(width: 28, height: 28)
            }
        }
    }

    // MARK: - Search Results Info

    private var searchResultsInfo: some View {
        HStack {
            if documentVM.searchResults.isEmpty && !documentVM.searchText.isEmpty {
                Text("No results found")
                    .font(.caption)
                    .foregroundColor(.secondary)
            } else {
                Text("\(documentVM.currentSearchIndex + 1) of \(documentVM.searchResults.count) results")
                    .font(.caption)
                    .foregroundColor(.secondary)
            }
            Spacer()
        }
        .padding(.horizontal, 16)
        .padding(.vertical, 4)
        .background(.ultraThinMaterial)
    }
}

struct SearchBarView_Previews: PreviewProvider {
    static var previews: some View {
        SearchBarView()
            .environmentObject(DocumentViewModel())
    }
}
