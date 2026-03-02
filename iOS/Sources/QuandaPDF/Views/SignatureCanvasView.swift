import SwiftUI
import UIKit

struct SignatureCanvasView: View {
    let onComplete: (UIImage) -> Void

    @State private var canvasView = SignatureCanvasUIView()
    @State private var lineWidth: CGFloat = 2.0
    @State private var strokeColor: Color = .black

    var body: some View {
        VStack(spacing: 0) {
            // Canvas
            SignatureCanvasRepresentable(
                canvasView: $canvasView,
                lineWidth: lineWidth,
                strokeColor: UIColor(strokeColor)
            )
            .frame(maxWidth: .infinity)
            .frame(height: 250)
            .background(Color.white)
            .cornerRadius(12)
            .overlay(
                RoundedRectangle(cornerRadius: 12)
                    .stroke(Color.secondary.opacity(0.3), lineWidth: 1)
            )
            .padding()

            // Baseline indicator
            Text("Sign above the line")
                .font(.caption)
                .foregroundColor(.secondary)
                .padding(.bottom, 8)

            Divider()

            // Controls
            VStack(spacing: 16) {
                // Color selection
                HStack(spacing: 12) {
                    Text("Color:")
                        .font(.subheadline)
                        .foregroundColor(.secondary)

                    ForEach([Color.black, Color.blue, Color.red, Color(uiColor: .darkGray)], id: \.self) { color in
                        Button(action: { strokeColor = color }) {
                            Circle()
                                .fill(color)
                                .frame(width: 28, height: 28)
                                .overlay(
                                    Circle()
                                        .stroke(
                                            strokeColor == color ? Color.accentColor : Color.clear,
                                            lineWidth: 2
                                        )
                                )
                        }
                    }

                    Spacer()
                }
                .padding(.horizontal)

                // Line width
                HStack {
                    Text("Thickness:")
                        .font(.subheadline)
                        .foregroundColor(.secondary)

                    Slider(value: $lineWidth, in: 1...8, step: 0.5)

                    Text("\(String(format: "%.1f", lineWidth))")
                        .font(.caption)
                        .foregroundColor(.secondary)
                        .frame(width: 30)
                }
                .padding(.horizontal)

                // Action buttons
                HStack(spacing: 16) {
                    Button(action: {
                        canvasView.clear()
                    }) {
                        HStack {
                            Image(systemName: "trash")
                            Text("Clear")
                        }
                        .font(.subheadline.weight(.medium))
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, 12)
                        .background(Color.secondary.opacity(0.1))
                        .foregroundColor(.primary)
                        .cornerRadius(10)
                    }

                    Button(action: {
                        if let image = canvasView.getSignatureImage() {
                            onComplete(image)
                        }
                    }) {
                        HStack {
                            Image(systemName: "checkmark")
                            Text("Done")
                        }
                        .font(.subheadline.weight(.medium))
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, 12)
                        .background(Color.accentColor)
                        .foregroundColor(.white)
                        .cornerRadius(10)
                    }
                }
                .padding(.horizontal)
            }
            .padding(.vertical, 12)

            Spacer()
        }
    }
}

// MARK: - UIViewRepresentable

struct SignatureCanvasRepresentable: UIViewRepresentable {
    @Binding var canvasView: SignatureCanvasUIView
    var lineWidth: CGFloat
    var strokeColor: UIColor

    func makeUIView(context: Context) -> SignatureCanvasUIView {
        canvasView.backgroundColor = .white
        canvasView.strokeColor = strokeColor
        canvasView.lineWidth = lineWidth
        return canvasView
    }

    func updateUIView(_ uiView: SignatureCanvasUIView, context: Context) {
        uiView.strokeColor = strokeColor
        uiView.lineWidth = lineWidth
    }
}

// MARK: - Canvas UIView

class SignatureCanvasUIView: UIView {
    var strokeColor: UIColor = .black
    var lineWidth: CGFloat = 2.0

    private var paths: [(UIBezierPath, UIColor, CGFloat)] = []
    private var currentPath: UIBezierPath?
    private var currentColor: UIColor = .black
    private var currentLineWidth: CGFloat = 2.0

    override init(frame: CGRect) {
        super.init(frame: frame)
        setup()
    }

    required init?(coder: NSCoder) {
        super.init(coder: coder)
        setup()
    }

    private func setup() {
        backgroundColor = .white
        isMultipleTouchEnabled = false
    }

    override func draw(_ rect: CGRect) {
        super.draw(rect)

        // Draw baseline
        let baselineY = bounds.height * 0.75
        let baselinePath = UIBezierPath()
        baselinePath.move(to: CGPoint(x: 20, y: baselineY))
        baselinePath.addLine(to: CGPoint(x: bounds.width - 20, y: baselineY))
        UIColor.lightGray.withAlphaComponent(0.4).setStroke()
        baselinePath.lineWidth = 1.0
        let dashPattern: [CGFloat] = [5, 5]
        baselinePath.setLineDash(dashPattern, count: dashPattern.count, phase: 0)
        baselinePath.stroke()

        // Draw completed paths
        for (path, color, width) in paths {
            color.setStroke()
            path.lineWidth = width
            path.lineCapStyle = .round
            path.lineJoinStyle = .round
            path.stroke()
        }

        // Draw current path
        if let currentPath = currentPath {
            currentColor.setStroke()
            currentPath.lineWidth = currentLineWidth
            currentPath.lineCapStyle = .round
            currentPath.lineJoinStyle = .round
            currentPath.stroke()
        }
    }

    override func touchesBegan(_ touches: Set<UITouch>, with event: UIEvent?) {
        guard let touch = touches.first else { return }
        let point = touch.location(in: self)

        currentPath = UIBezierPath()
        currentPath?.move(to: point)
        currentColor = strokeColor
        currentLineWidth = lineWidth
    }

    override func touchesMoved(_ touches: Set<UITouch>, with event: UIEvent?) {
        guard let touch = touches.first, let path = currentPath else { return }
        let point = touch.location(in: self)
        path.addLine(to: point)
        setNeedsDisplay()
    }

    override func touchesEnded(_ touches: Set<UITouch>, with event: UIEvent?) {
        guard let path = currentPath else { return }
        paths.append((path, currentColor, currentLineWidth))
        currentPath = nil
        setNeedsDisplay()
    }

    override func touchesCancelled(_ touches: Set<UITouch>, with event: UIEvent?) {
        currentPath = nil
        setNeedsDisplay()
    }

    func clear() {
        paths.removeAll()
        currentPath = nil
        setNeedsDisplay()
    }

    func getSignatureImage() -> UIImage? {
        guard !paths.isEmpty else { return nil }

        // Calculate bounding box of all paths
        var minX: CGFloat = .greatestFiniteMagnitude
        var minY: CGFloat = .greatestFiniteMagnitude
        var maxX: CGFloat = -.greatestFiniteMagnitude
        var maxY: CGFloat = -.greatestFiniteMagnitude

        for (path, _, width) in paths {
            let padded = path.bounds.insetBy(dx: -width, dy: -width)
            minX = min(minX, padded.minX)
            minY = min(minY, padded.minY)
            maxX = max(maxX, padded.maxX)
            maxY = max(maxY, padded.maxY)
        }

        let padding: CGFloat = 10
        let signatureBounds = CGRect(
            x: minX - padding,
            y: minY - padding,
            width: maxX - minX + 2 * padding,
            height: maxY - minY + 2 * padding
        )

        let renderer = UIGraphicsImageRenderer(size: signatureBounds.size)
        return renderer.image { context in
            context.cgContext.translateBy(x: -signatureBounds.origin.x, y: -signatureBounds.origin.y)

            for (path, color, width) in paths {
                color.setStroke()
                path.lineWidth = width
                path.lineCapStyle = .round
                path.lineJoinStyle = .round
                path.stroke()
            }
        }
    }

    var isEmpty: Bool {
        paths.isEmpty && currentPath == nil
    }
}

struct SignatureCanvasView_Previews: PreviewProvider {
    static var previews: some View {
        SignatureCanvasView { _ in }
    }
}
