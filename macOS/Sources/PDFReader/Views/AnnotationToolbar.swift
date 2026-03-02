import SwiftUI

struct AnnotationToolbar: View {
    @ObservedObject var annotationViewModel: AnnotationViewModel
    @ObservedObject var documentViewModel: DocumentViewModel

    var body: some View {
        HStack(spacing: 12) {
            ForEach(AnnotationTool.allCases) { tool in
                Button {
                    annotationViewModel.currentTool = tool
                } label: {
                    Image(systemName: tool.systemImage)
                        .frame(width: 28, height: 28)
                }
                .buttonStyle(.bordered)
                .tint(annotationViewModel.currentTool == tool ? .accentColor : nil)
                .help(tool.label)
            }

            if annotationViewModel.currentTool == .highlight {
                Divider().frame(height: 20)

                ForEach(HighlightColor.allCases) { color in
                    Button {
                        annotationViewModel.highlightColor = color
                    } label: {
                        Circle()
                            .fill(color.swiftUIColor)
                            .frame(width: 18, height: 18)
                            .overlay {
                                if annotationViewModel.highlightColor == color {
                                    Circle()
                                        .strokeBorder(.primary, lineWidth: 2)
                                }
                            }
                    }
                    .buttonStyle(.plain)
                }

                Button("Apply") {
                    annotationViewModel.addHighlight(for: documentViewModel.currentSelection)
                }
                .buttonStyle(.borderedProminent)
                .controlSize(.small)
                .disabled(documentViewModel.currentSelection == nil)
            }

            Spacer()
        }
        .padding(.horizontal, 12)
        .padding(.vertical, 6)
        .background(.bar)
    }
}
