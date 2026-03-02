import SwiftUI
import PDFKit

struct FormFieldView: View {
    @ObservedObject var documentVM: DocumentViewModel
    @Environment(\.dismiss) private var dismiss

    @State private var formFields: [FormField] = []

    struct FormField: Identifiable {
        let id = UUID()
        let annotation: PDFAnnotation
        let page: PDFPage
        let pageIndex: Int
        var value: String

        var fieldName: String {
            annotation.fieldName ?? "Field"
        }

        var fieldType: String {
            if annotation.widgetFieldType == .button {
                return "Button"
            } else if annotation.widgetFieldType == .choice {
                return "Choice"
            } else if annotation.widgetFieldType == .signature {
                return "Signature"
            } else {
                return "Text"
            }
        }
    }

    var body: some View {
        VStack(spacing: 0) {
            HStack {
                Text("Form Fields")
                    .font(.title2)
                    .fontWeight(.semibold)
                Spacer()
                Text("\(formFields.count) fields found")
                    .foregroundStyle(.secondary)
                Button("Done") { dismiss() }
            }
            .padding()

            Divider()

            if formFields.isEmpty {
                emptyState
            } else {
                fieldList
            }
        }
        .frame(minWidth: 500, minHeight: 400)
        .onAppear { detectFormFields() }
    }

    private var emptyState: some View {
        VStack(spacing: 12) {
            Spacer()
            Image(systemName: "list.bullet.rectangle")
                .font(.system(size: 48))
                .foregroundStyle(.secondary)
            Text("No form fields detected")
                .font(.title3)
                .foregroundStyle(.secondary)
            Text("This PDF doesn't contain interactive form fields")
                .font(.callout)
                .foregroundStyle(.tertiary)
            Spacer()
        }
    }

    private var fieldList: some View {
        List {
            ForEach(Array(formFields.enumerated()), id: \.element.id) { index, field in
                HStack {
                    VStack(alignment: .leading, spacing: 2) {
                        Text(field.fieldName)
                            .font(.callout)
                            .fontWeight(.medium)
                        Text("Page \(field.pageIndex + 1) \u{2022} \(field.fieldType)")
                            .font(.caption)
                            .foregroundStyle(.secondary)
                    }

                    Spacer()

                    if field.fieldType == "Text" {
                        TextField("Enter value", text: $formFields[index].value)
                            .textFieldStyle(.roundedBorder)
                            .frame(width: 200)
                            .onChange(of: formFields[index].value) { _, newValue in
                                formFields[index].annotation.widgetStringValue = newValue
                                documentVM.pdfView?.setNeedsDisplay(documentVM.pdfView!.bounds)
                            }
                    } else if field.fieldType == "Button" {
                        Toggle("", isOn: Binding(
                            get: { field.annotation.buttonWidgetState == .onState },
                            set: { newValue in
                                formFields[index].annotation.buttonWidgetState = newValue ? .onState : .offState
                            }
                        ))
                    } else {
                        Text(field.value)
                            .foregroundStyle(.secondary)
                    }

                    Button {
                        documentVM.goToPage(field.pageIndex)
                    } label: {
                        Image(systemName: "arrow.right.circle")
                    }
                    .buttonStyle(.borderless)
                    .help("Go to field")
                }
            }
        }
    }

    private func detectFormFields() {
        guard let doc = documentVM.pdfDocument else { return }
        formFields = []

        for i in 0..<doc.pageCount {
            guard let page = doc.page(at: i) else { continue }
            for annotation in page.annotations {
                if annotation.widgetFieldType == .text ||
                   annotation.widgetFieldType == .button ||
                   annotation.widgetFieldType == .choice {
                    formFields.append(FormField(
                        annotation: annotation,
                        page: page,
                        pageIndex: i,
                        value: annotation.widgetStringValue ?? ""
                    ))
                }
            }
        }
    }
}
