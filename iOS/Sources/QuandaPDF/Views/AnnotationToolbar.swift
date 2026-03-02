import SwiftUI

struct AnnotationToolbar: View {
    @EnvironmentObject var annotationVM: AnnotationViewModel
    @Environment(\.colorScheme) var colorScheme

    @State private var showColorOptions = false
    @State private var showStyleSheet = false

    private let mainTools: [AnnotationTool] = [
        .highlight, .underline, .strikethrough, .note,
        .freehand, .text, .rectangle, .oval, .line, .arrow, .eraser
    ]

    var body: some View {
        VStack(spacing: 0) {
            ScrollView(.horizontal, showsIndicators: false) {
                HStack(spacing: 6) {
                    // Selection/pointer tool
                    toolButton(for: .none)

                    Divider()
                        .frame(height: 28)

                    ForEach(mainTools) { tool in
                        toolButton(for: tool)
                    }

                    Divider()
                        .frame(height: 28)

                    // Color button
                    Button(action: { showColorOptions.toggle() }) {
                        Circle()
                            .fill(annotationVM.annotationStyle.color)
                            .frame(width: 24, height: 24)
                            .overlay(
                                Circle()
                                    .stroke(Color.primary.opacity(0.3), lineWidth: 1)
                            )
                    }

                    // Style options button
                    Button(action: { showStyleSheet = true }) {
                        Image(systemName: "slider.horizontal.3")
                            .font(.subheadline)
                            .frame(width: 36, height: 36)
                            .background(
                                RoundedRectangle(cornerRadius: 8)
                                    .fill(Color.secondary.opacity(0.1))
                            )
                    }

                    // Undo button
                    if !annotationVM.undoStack.isEmpty {
                        Button(action: { annotationVM.undoLastAnnotation() }) {
                            Image(systemName: "arrow.uturn.backward")
                                .font(.subheadline)
                                .frame(width: 36, height: 36)
                                .background(
                                    RoundedRectangle(cornerRadius: 8)
                                        .fill(Color.secondary.opacity(0.1))
                                )
                        }
                    }
                }
                .padding(.horizontal, 12)
            }
            .padding(.vertical, 8)
            .background(.ultraThinMaterial)

            // Color picker row
            if showColorOptions {
                colorPickerRow
            }

            Divider()
        }
        .sheet(isPresented: $showStyleSheet) {
            AnnotationStyleSheet(annotationVM: annotationVM)
        }
    }

    // MARK: - Tool Button

    private func toolButton(for tool: AnnotationTool) -> some View {
        Button(action: { annotationVM.selectTool(tool) }) {
            VStack(spacing: 2) {
                Image(systemName: tool.systemImage)
                    .font(.system(size: 16))
                    .frame(width: 36, height: 28)

                Text(tool.rawValue)
                    .font(.system(size: 8))
                    .lineLimit(1)
            }
            .frame(width: 44, height: 44)
            .background(
                RoundedRectangle(cornerRadius: 8)
                    .fill(annotationVM.currentTool == tool
                        ? Color.accentColor.opacity(0.2)
                        : Color.clear)
            )
            .overlay(
                RoundedRectangle(cornerRadius: 8)
                    .stroke(
                        annotationVM.currentTool == tool
                            ? Color.accentColor
                            : Color.clear,
                        lineWidth: 1.5
                    )
            )
        }
        .foregroundColor(annotationVM.currentTool == tool ? .accentColor : .primary)
    }

    // MARK: - Color Picker Row

    private var colorPickerRow: some View {
        ScrollView(.horizontal, showsIndicators: false) {
            HStack(spacing: 8) {
                ForEach(AnnotationColorOption.allOptions) { option in
                    Button(action: {
                        annotationVM.setColor(option.color)
                    }) {
                        Circle()
                            .fill(option.color)
                            .frame(width: 30, height: 30)
                            .overlay(
                                Circle()
                                    .stroke(
                                        annotationVM.annotationStyle.color == option.color
                                            ? Color.accentColor
                                            : Color.primary.opacity(0.2),
                                        lineWidth: annotationVM.annotationStyle.color == option.color ? 2.5 : 1
                                    )
                            )
                    }
                }

                ColorPicker("", selection: $annotationVM.annotationStyle.color)
                    .labelsHidden()
                    .frame(width: 30, height: 30)
            }
            .padding(.horizontal, 12)
        }
        .padding(.vertical, 8)
        .background(.ultraThinMaterial)
    }
}

// MARK: - Annotation Style Sheet

struct AnnotationStyleSheet: View {
    @ObservedObject var annotationVM: AnnotationViewModel
    @Environment(\.dismiss) var dismiss

    var body: some View {
        NavigationStack {
            Form {
                Section("Tool") {
                    Text(annotationVM.currentTool.rawValue)
                        .foregroundColor(.secondary)
                }

                Section("Color") {
                    ColorPicker("Annotation Color", selection: $annotationVM.annotationStyle.color)
                }

                Section("Opacity") {
                    HStack {
                        Text("Opacity")
                        Spacer()
                        Text("\(Int(annotationVM.annotationStyle.opacity * 100))%")
                            .foregroundColor(.secondary)
                    }
                    Slider(value: $annotationVM.annotationStyle.opacity, in: 0.1...1.0, step: 0.05)
                }

                if annotationVM.currentTool == .freehand ||
                    annotationVM.currentTool == .rectangle ||
                    annotationVM.currentTool == .oval ||
                    annotationVM.currentTool == .line ||
                    annotationVM.currentTool == .arrow {
                    Section("Line Width") {
                        HStack {
                            Text("Width")
                            Spacer()
                            Text("\(String(format: "%.1f", annotationVM.annotationStyle.lineWidth)) pt")
                                .foregroundColor(.secondary)
                        }
                        Slider(value: $annotationVM.annotationStyle.lineWidth, in: 0.5...20.0, step: 0.5)

                        // Preview
                        HStack {
                            Spacer()
                            Rectangle()
                                .fill(annotationVM.annotationStyle.color)
                                .frame(width: 100, height: annotationVM.annotationStyle.lineWidth)
                            Spacer()
                        }
                        .padding(.vertical, 8)
                    }
                }

                if annotationVM.currentTool == .text {
                    Section("Font") {
                        HStack {
                            Text("Font Size")
                            Spacer()
                            Text("\(Int(annotationVM.annotationStyle.fontSize)) pt")
                                .foregroundColor(.secondary)
                        }
                        Slider(value: $annotationVM.annotationStyle.fontSize, in: 8...72, step: 1)

                        Picker("Font", selection: $annotationVM.annotationStyle.fontName) {
                            Text("Helvetica").tag("Helvetica")
                            Text("Times New Roman").tag("TimesNewRomanPSMT")
                            Text("Courier").tag("Courier")
                            Text("Arial").tag("ArialMT")
                            Text("Georgia").tag("Georgia")
                        }
                    }
                }
            }
            .navigationTitle("Style Options")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .topBarTrailing) {
                    Button("Done") { dismiss() }
                }
            }
        }
        .presentationDetents([.medium, .large])
    }
}

struct AnnotationToolbar_Previews: PreviewProvider {
    static var previews: some View {
        AnnotationToolbar()
            .environmentObject(AnnotationViewModel())
    }
}
