import SwiftUI

struct AppCommands: Commands {
    var body: some Commands {
        CommandGroup(replacing: .newItem) {
            Button("New Document...") {
                NotificationCenter.default.post(name: .newDocument, object: nil)
            }
            .keyboardShortcut(.newDocument)

            Button("Open...") {
                NotificationCenter.default.post(name: .openFile, object: nil)
            }
            .keyboardShortcut(.openFile)

            Divider()

            Button("Import Images as PDF...") {
                NotificationCenter.default.post(name: .importImages, object: nil)
            }

            Button("Create PDF from Clipboard") {
                NotificationCenter.default.post(name: .clipboardToPDF, object: nil)
            }
        }

        CommandGroup(after: .toolbar) {
            Button("Zoom In") {
                NotificationCenter.default.post(name: .zoomIn, object: nil)
            }
            .keyboardShortcut(.zoomIn)

            Button("Zoom Out") {
                NotificationCenter.default.post(name: .zoomOut, object: nil)
            }
            .keyboardShortcut(.zoomOut)

            Button("Zoom to Fit") {
                NotificationCenter.default.post(name: .zoomToFit, object: nil)
            }
            .keyboardShortcut(.zoomToFit)

            Divider()

            Button("Single Page") {
                NotificationCenter.default.post(name: .setDisplayMode, object: PDFDisplayModeValue.singlePage)
            }

            Button("Single Page Continuous") {
                NotificationCenter.default.post(name: .setDisplayMode, object: PDFDisplayModeValue.singlePageContinuous)
            }

            Button("Two Pages") {
                NotificationCenter.default.post(name: .setDisplayMode, object: PDFDisplayModeValue.twoUp)
            }

            Button("Two Pages Continuous") {
                NotificationCenter.default.post(name: .setDisplayMode, object: PDFDisplayModeValue.twoUpContinuous)
            }
        }

        CommandGroup(after: .textEditing) {
            Button("Find...") {
                NotificationCenter.default.post(name: .toggleSearch, object: nil)
            }
            .keyboardShortcut(.search)
        }

        CommandMenu("Go") {
            Button("Next Page") {
                NotificationCenter.default.post(name: .nextPage, object: nil)
            }
            .keyboardShortcut(.nextPage)

            Button("Previous Page") {
                NotificationCenter.default.post(name: .previousPage, object: nil)
            }
            .keyboardShortcut(.previousPage)

            Divider()

            Button("First Page") {
                NotificationCenter.default.post(name: .firstPage, object: nil)
            }
            .keyboardShortcut(.firstPage)

            Button("Last Page") {
                NotificationCenter.default.post(name: .lastPage, object: nil)
            }
            .keyboardShortcut(.lastPage)

            Divider()

            Button("Add/Remove Bookmark") {
                NotificationCenter.default.post(name: .toggleBookmark, object: nil)
            }
            .keyboardShortcut(.addBookmark)
        }

        CommandMenu("Tools") {
            Button("Page Management...") {
                NotificationCenter.default.post(name: .showPageManagement, object: nil)
            }
            .keyboardShortcut(.pageManagement)

            Divider()

            Button("Sign Document...") {
                NotificationCenter.default.post(name: .showSignature, object: nil)
            }
            .keyboardShortcut(.signDocument)

            Button("Password Protection...") {
                NotificationCenter.default.post(name: .showPasswordProtection, object: nil)
            }

            Button("Add Watermark...") {
                NotificationCenter.default.post(name: .showWatermark, object: nil)
            }

            Divider()

            Button("Compare Documents...") {
                NotificationCenter.default.post(name: .showCompare, object: nil)
            }

            Button("Export as Text...") {
                NotificationCenter.default.post(name: .exportAsText, object: nil)
            }

            Divider()

            Button("OCR Current Page") {
                NotificationCenter.default.post(name: .ocrCurrentPage, object: nil)
            }
            .keyboardShortcut(.ocrCurrentPage)

            Button("OCR Entire Document") {
                NotificationCenter.default.post(name: .ocrDocument, object: nil)
            }

            Divider()

            Button("Export...") {
                NotificationCenter.default.post(name: .showExport, object: nil)
            }
            .keyboardShortcut(.exportDocument)
        }
    }
}

// MARK: - Notification Names

extension Notification.Name {
    static let openFile = Notification.Name("openFile")
    static let newDocument = Notification.Name("newDocument")
    static let importImages = Notification.Name("importImages")
    static let clipboardToPDF = Notification.Name("clipboardToPDF")
    static let zoomIn = Notification.Name("zoomIn")
    static let zoomOut = Notification.Name("zoomOut")
    static let zoomToFit = Notification.Name("zoomToFit")
    static let setDisplayMode = Notification.Name("setDisplayMode")
    static let nextPage = Notification.Name("nextPage")
    static let previousPage = Notification.Name("previousPage")
    static let firstPage = Notification.Name("firstPage")
    static let lastPage = Notification.Name("lastPage")
    static let toggleSearch = Notification.Name("toggleSearch")
    static let toggleBookmark = Notification.Name("toggleBookmark")
    static let ocrCurrentPage = Notification.Name("ocrCurrentPage")
    static let ocrDocument = Notification.Name("ocrDocument")
    static let showExport = Notification.Name("showExport")
    static let showSignature = Notification.Name("showSignature")
    static let showPageManagement = Notification.Name("showPageManagement")
    static let showPasswordProtection = Notification.Name("showPasswordProtection")
    static let showWatermark = Notification.Name("showWatermark")
    static let showCompare = Notification.Name("showCompare")
    static let exportAsText = Notification.Name("exportAsText")
}

enum PDFDisplayModeValue {
    case singlePage
    case singlePageContinuous
    case twoUp
    case twoUpContinuous
}
