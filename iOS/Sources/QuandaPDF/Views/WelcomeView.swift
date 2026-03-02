import SwiftUI

struct WelcomeView: View {
    let onOpenFile: () -> Void
    let onNewDocument: () -> Void

    @EnvironmentObject var documentVM: DocumentViewModel
    @Environment(\.colorScheme) var colorScheme

    var body: some View {
        ScrollView {
            VStack(spacing: 32) {
                Spacer(minLength: 40)

                appIcon

                titleSection

                actionButtons

                if !documentVM.recentDocuments.isEmpty {
                    recentDocumentsSection
                }

                featuresSection

                Spacer(minLength: 40)
            }
            .padding(.horizontal, 24)
        }
        .background(backgroundGradient)
    }

    // MARK: - App Icon

    private var appIcon: some View {
        ZStack {
            RoundedRectangle(cornerRadius: 24)
                .fill(
                    LinearGradient(
                        gradient: Gradient(colors: [.blue, .indigo]),
                        startPoint: .topLeading,
                        endPoint: .bottomTrailing
                    )
                )
                .frame(width: 100, height: 100)
                .shadow(color: .blue.opacity(0.3), radius: 10, x: 0, y: 5)

            Image(systemName: "doc.text.fill")
                .font(.system(size: 44))
                .foregroundColor(.white)
        }
    }

    // MARK: - Title Section

    private var titleSection: some View {
        VStack(spacing: 8) {
            Text("Quanda PDF")
                .font(.system(size: 34, weight: .bold))
                .foregroundStyle(
                    LinearGradient(
                        colors: [.primary, .primary.opacity(0.7)],
                        startPoint: .leading,
                        endPoint: .trailing
                    )
                )

            Text("Read, annotate, and manage your PDF documents")
                .font(.subheadline)
                .foregroundColor(.secondary)
                .multilineTextAlignment(.center)
        }
    }

    // MARK: - Action Buttons

    private var actionButtons: some View {
        VStack(spacing: 12) {
            Button(action: onOpenFile) {
                HStack(spacing: 12) {
                    Image(systemName: "folder.fill")
                        .font(.title3)
                    Text("Open PDF")
                        .font(.headline)
                }
                .frame(maxWidth: .infinity)
                .padding(.vertical, 16)
                .background(Color.accentColor)
                .foregroundColor(.white)
                .cornerRadius(14)
            }

            Button(action: onNewDocument) {
                HStack(spacing: 12) {
                    Image(systemName: "doc.badge.plus")
                        .font(.title3)
                    Text("Create New Document")
                        .font(.headline)
                }
                .frame(maxWidth: .infinity)
                .padding(.vertical, 16)
                .background(Color.secondary.opacity(0.15))
                .foregroundColor(.primary)
                .cornerRadius(14)
            }
        }
        .frame(maxWidth: 400)
    }

    // MARK: - Recent Documents

    private var recentDocumentsSection: some View {
        VStack(alignment: .leading, spacing: 12) {
            Text("Recent Documents")
                .font(.headline)
                .foregroundColor(.secondary)
                .padding(.leading, 4)

            VStack(spacing: 4) {
                ForEach(documentVM.recentDocuments.prefix(5), id: \.absoluteString) { url in
                    Button(action: {
                        documentVM.openDocument(at: url)
                    }) {
                        HStack(spacing: 12) {
                            Image(systemName: "doc.fill")
                                .foregroundColor(.accentColor)
                                .font(.title3)

                            VStack(alignment: .leading, spacing: 2) {
                                Text(url.deletingPathExtension().lastPathComponent)
                                    .font(.subheadline.weight(.medium))
                                    .foregroundColor(.primary)
                                    .lineLimit(1)

                                Text(url.lastPathComponent)
                                    .font(.caption)
                                    .foregroundColor(.secondary)
                                    .lineLimit(1)
                            }

                            Spacer()

                            Image(systemName: "chevron.right")
                                .font(.caption)
                                .foregroundColor(.secondary)
                        }
                        .padding(.horizontal, 16)
                        .padding(.vertical, 12)
                        .background(
                            RoundedRectangle(cornerRadius: 10)
                                .fill(Color.secondary.opacity(0.08))
                        )
                    }
                }
            }
        }
        .frame(maxWidth: 500)
    }

    // MARK: - Features Section

    private var featuresSection: some View {
        VStack(alignment: .leading, spacing: 16) {
            Text("Features")
                .font(.headline)
                .foregroundColor(.secondary)
                .padding(.leading, 4)

            LazyVGrid(
                columns: [
                    GridItem(.flexible(), spacing: 12),
                    GridItem(.flexible(), spacing: 12),
                ],
                spacing: 12
            ) {
                FeatureCard(icon: "pencil.tip.crop.circle", title: "Annotate", description: "Highlight, draw, and add notes")
                FeatureCard(icon: "bookmark.fill", title: "Bookmarks", description: "Save your favorite pages")
                FeatureCard(icon: "signature", title: "Sign", description: "Digital signatures")
                FeatureCard(icon: "magnifyingglass", title: "Search", description: "Find text in documents")
                FeatureCard(icon: "doc.on.doc", title: "Manage", description: "Reorder, rotate, delete pages")
                FeatureCard(icon: "text.viewfinder", title: "OCR", description: "Extract text from images")
            }
        }
        .frame(maxWidth: 500)
    }

    // MARK: - Background

    private var backgroundGradient: some View {
        LinearGradient(
            gradient: Gradient(colors: [
                colorScheme == .dark ? Color.black : Color(.systemBackground),
                colorScheme == .dark ? Color(.systemGray6) : Color(.systemGray6).opacity(0.5),
            ]),
            startPoint: .top,
            endPoint: .bottom
        )
        .ignoresSafeArea()
    }
}

// MARK: - Feature Card

struct FeatureCard: View {
    let icon: String
    let title: String
    let description: String

    var body: some View {
        VStack(spacing: 8) {
            Image(systemName: icon)
                .font(.title2)
                .foregroundColor(.accentColor)

            Text(title)
                .font(.subheadline.weight(.semibold))
                .foregroundColor(.primary)

            Text(description)
                .font(.caption)
                .foregroundColor(.secondary)
                .multilineTextAlignment(.center)
                .lineLimit(2)
        }
        .frame(maxWidth: .infinity)
        .padding(.vertical, 16)
        .padding(.horizontal, 8)
        .background(
            RoundedRectangle(cornerRadius: 12)
                .fill(Color.secondary.opacity(0.08))
        )
    }
}

struct WelcomeView_Previews: PreviewProvider {
    static var previews: some View {
        WelcomeView(
            onOpenFile: {},
            onNewDocument: {}
        )
        .environmentObject(DocumentViewModel())
    }
}
