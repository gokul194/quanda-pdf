import Foundation

struct Bookmark: Identifiable, Codable, Equatable {
    let id: UUID
    let pageIndex: Int
    var label: String
    let dateAdded: Date

    init(pageIndex: Int, label: String = "") {
        self.id = UUID()
        self.pageIndex = pageIndex
        self.label = label.isEmpty ? "Page \(pageIndex + 1)" : label
        self.dateAdded = Date()
    }
}
