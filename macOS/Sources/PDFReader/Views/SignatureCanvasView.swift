import SwiftUI
import AppKit

struct SignatureCanvasView: NSViewRepresentable {
    @Binding var signatureImage: NSImage?

    func makeNSView(context: Context) -> SignatureCanvasNSView {
        let canvas = SignatureCanvasNSView()
        canvas.onSignatureChanged = { image in
            DispatchQueue.main.async {
                self.signatureImage = image
            }
        }
        return canvas
    }

    func updateNSView(_ nsView: SignatureCanvasNSView, context: Context) {}

    static func dismantleNSView(_ nsView: SignatureCanvasNSView, coordinator: ()) {
        nsView.onSignatureChanged = nil
    }
}

class SignatureCanvasNSView: NSView {
    private var paths: [NSBezierPath] = []
    private var currentPath: NSBezierPath?
    var onSignatureChanged: ((NSImage?) -> Void)?

    override var isFlipped: Bool { true }

    override init(frame: NSRect) {
        super.init(frame: frame)
        wantsLayer = true
        layer?.backgroundColor = NSColor.white.cgColor
        layer?.cornerRadius = 8
        layer?.borderWidth = 1
        layer?.borderColor = NSColor.separatorColor.cgColor
    }

    required init?(coder: NSCoder) {
        fatalError("init(coder:) not implemented")
    }

    override func mouseDown(with event: NSEvent) {
        let point = convert(event.locationInWindow, from: nil)
        currentPath = NSBezierPath()
        currentPath?.lineWidth = 2.0
        currentPath?.lineCapStyle = .round
        currentPath?.lineJoinStyle = .round
        currentPath?.move(to: point)
    }

    override func mouseDragged(with event: NSEvent) {
        guard let path = currentPath else { return }
        let point = convert(event.locationInWindow, from: nil)
        path.line(to: point)
        needsDisplay = true
    }

    override func mouseUp(with event: NSEvent) {
        if let path = currentPath {
            paths.append(path)
            currentPath = nil
            onSignatureChanged?(exportAsImage())
        }
    }

    override func draw(_ dirtyRect: NSRect) {
        super.draw(dirtyRect)

        NSColor.white.setFill()
        dirtyRect.fill()

        // Draw guide line
        NSColor.systemGray.withAlphaComponent(0.3).setStroke()
        let guidePath = NSBezierPath()
        guidePath.lineWidth = 0.5
        let guideY = bounds.height * 0.7
        guidePath.move(to: CGPoint(x: 20, y: guideY))
        guidePath.line(to: CGPoint(x: bounds.width - 20, y: guideY))
        let dashPattern: [CGFloat] = [4, 4]
        guidePath.setLineDash(dashPattern, count: 2, phase: 0)
        guidePath.stroke()

        // Draw signature strokes
        NSColor.black.setStroke()
        for path in paths {
            path.stroke()
        }
        currentPath?.stroke()
    }

    func clear() {
        paths.removeAll()
        currentPath = nil
        needsDisplay = true
        onSignatureChanged?(nil)
    }

    func exportAsImage() -> NSImage? {
        guard !paths.isEmpty else { return nil }

        let image = NSImage(size: bounds.size)
        image.lockFocus()

        NSColor.clear.setFill()
        bounds.fill()

        NSColor.black.setStroke()
        for path in paths {
            path.stroke()
        }

        image.unlockFocus()
        return image
    }
}
