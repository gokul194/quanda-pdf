import Foundation
import UIKit

struct SignatureModel: Identifiable, Codable {
    let id: UUID
    let name: String
    let dateCreated: Date
    let imageData: Data

    init(id: UUID = UUID(), name: String, dateCreated: Date = Date(), image: UIImage) {
        self.id = id
        self.name = name
        self.dateCreated = dateCreated
        self.imageData = image.pngData() ?? Data()
    }

    init(id: UUID = UUID(), name: String, dateCreated: Date = Date(), imageData: Data) {
        self.id = id
        self.name = name
        self.dateCreated = dateCreated
        self.imageData = imageData
    }

    var image: UIImage? {
        UIImage(data: imageData)
    }
}

struct SignaturePath: Codable {
    var points: [[CGFloat]]

    init(points: [CGPoint] = []) {
        self.points = points.map { [$0.x, $0.y] }
    }

    var cgPoints: [CGPoint] {
        points.map { CGPoint(x: $0[0], y: $0[1]) }
    }

    func toBezierPath() -> UIBezierPath {
        let path = UIBezierPath()
        let pts = cgPoints
        guard pts.count > 1 else { return path }

        path.move(to: pts[0])
        for i in 1..<pts.count {
            path.addLine(to: pts[i])
        }
        return path
    }
}

struct SignatureDrawing: Codable {
    var paths: [SignaturePath]
    var lineWidth: CGFloat
    var color: CodableColor

    init(paths: [SignaturePath] = [], lineWidth: CGFloat = 2.0, color: CodableColor = CodableColor(red: 0, green: 0, blue: 0, alpha: 1)) {
        self.paths = paths
        self.lineWidth = lineWidth
        self.color = color
    }

    func renderToImage(size: CGSize) -> UIImage? {
        let renderer = UIGraphicsImageRenderer(size: size)
        return renderer.image { context in
            let ctx = context.cgContext
            ctx.setStrokeColor(UIColor(red: color.red, green: color.green, blue: color.blue, alpha: color.alpha).cgColor)
            ctx.setLineWidth(lineWidth)
            ctx.setLineCap(.round)
            ctx.setLineJoin(.round)

            for signaturePath in paths {
                let bezierPath = signaturePath.toBezierPath()
                bezierPath.lineWidth = lineWidth
                bezierPath.lineCapStyle = .round
                bezierPath.lineJoinStyle = .round
                bezierPath.stroke()
            }
        }
    }
}

struct CodableColor: Codable {
    let red: CGFloat
    let green: CGFloat
    let blue: CGFloat
    let alpha: CGFloat

    init(red: CGFloat, green: CGFloat, blue: CGFloat, alpha: CGFloat) {
        self.red = red
        self.green = green
        self.blue = blue
        self.alpha = alpha
    }

    init(uiColor: UIColor) {
        var r: CGFloat = 0
        var g: CGFloat = 0
        var b: CGFloat = 0
        var a: CGFloat = 0
        uiColor.getRed(&r, green: &g, blue: &b, alpha: &a)
        self.red = r
        self.green = g
        self.blue = b
        self.alpha = a
    }

    var uiColor: UIColor {
        UIColor(red: red, green: green, blue: blue, alpha: alpha)
    }
}

struct SignatureStore {
    private static let key = "QuandaPDF_Signatures"

    static func loadAll() -> [SignatureModel] {
        guard let data = UserDefaults.standard.data(forKey: key),
              let signatures = try? JSONDecoder().decode([SignatureModel].self, from: data) else {
            return []
        }
        return signatures
    }

    static func saveAll(_ signatures: [SignatureModel]) {
        if let data = try? JSONEncoder().encode(signatures) {
            UserDefaults.standard.set(data, forKey: key)
        }
    }

    static func add(_ signature: SignatureModel) {
        var all = loadAll()
        all.append(signature)
        saveAll(all)
    }

    static func remove(withID id: UUID) {
        var all = loadAll()
        all.removeAll { $0.id == id }
        saveAll(all)
    }
}
