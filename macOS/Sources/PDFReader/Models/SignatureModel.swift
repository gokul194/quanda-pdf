import Foundation

struct SavedSignature: Identifiable, Codable {
    let id: UUID
    var name: String
    let imageData: Data
    let dateCreated: Date

    init(name: String, imageData: Data) {
        self.id = UUID()
        self.name = name
        self.imageData = imageData
        self.dateCreated = Date()
    }
}
