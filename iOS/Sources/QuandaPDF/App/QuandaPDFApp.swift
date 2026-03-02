import SwiftUI
import PDFKit

@main
struct QuandaPDFApp: App {
    @StateObject private var documentViewModel = DocumentViewModel()
    @StateObject private var annotationViewModel = AnnotationViewModel()
    @StateObject private var bookmarkViewModel = BookmarkViewModel()
    @StateObject private var signatureViewModel = SignatureViewModel()

    var body: some Scene {
        WindowGroup {
            ContentView()
                .environmentObject(documentViewModel)
                .environmentObject(annotationViewModel)
                .environmentObject(bookmarkViewModel)
                .environmentObject(signatureViewModel)
                .onOpenURL { url in
                    documentViewModel.openDocument(at: url)
                }
        }
    }
}
