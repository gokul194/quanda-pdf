import AppKit
import CoreGraphics
import Foundation

// MARK: - Quanda Brand Logo Generator
// Modern, professional logo for Quanda product suite

func createQuandaLogo(size: CGFloat, outputPath: String) {
    let scale: CGFloat = 1.0
    let pixelSize = Int(size * scale)

    guard let context = CGContext(
        data: nil,
        width: pixelSize,
        height: pixelSize,
        bitsPerComponent: 8,
        bytesPerRow: 0,
        space: CGColorSpaceCreateDeviceRGB(),
        bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue
    ) else { return }

    let s = size
    let ctx = context

    // ========================================
    // BACKGROUND - Gradient rounded square
    // ========================================
    let cornerRadius = s * 0.22
    let bgRect = CGRect(x: 0, y: 0, width: s, height: s)
    let bgPath = CGPath(roundedRect: bgRect, cornerWidth: cornerRadius, cornerHeight: cornerRadius, transform: nil)

    // Deep blue gradient background
    ctx.saveGState()
    ctx.addPath(bgPath)
    ctx.clip()

    let gradientColors = [
        CGColor(red: 0.08, green: 0.16, blue: 0.55, alpha: 1.0),  // Deep navy #142B8C
        CGColor(red: 0.10, green: 0.32, blue: 0.85, alpha: 1.0),  // Vibrant blue #1A52D9
        CGColor(red: 0.15, green: 0.45, blue: 0.95, alpha: 1.0),  // Bright blue #2673F2
    ] as CFArray
    let gradientLocations: [CGFloat] = [0.0, 0.6, 1.0]

    if let gradient = CGGradient(colorsSpace: CGColorSpaceCreateDeviceRGB(), colors: gradientColors, locations: gradientLocations) {
        ctx.drawLinearGradient(
            gradient,
            start: CGPoint(x: 0, y: s),
            end: CGPoint(x: s, y: 0),
            options: []
        )
    }
    ctx.restoreGState()

    // ========================================
    // SUBTLE LIGHT EFFECT - top-left glow
    // ========================================
    ctx.saveGState()
    ctx.addPath(bgPath)
    ctx.clip()

    let glowColors = [
        CGColor(red: 1, green: 1, blue: 1, alpha: 0.15),
        CGColor(red: 1, green: 1, blue: 1, alpha: 0.0),
    ] as CFArray

    if let glowGradient = CGGradient(colorsSpace: CGColorSpaceCreateDeviceRGB(), colors: glowColors, locations: [0.0, 1.0]) {
        ctx.drawRadialGradient(
            glowGradient,
            startCenter: CGPoint(x: s * 0.25, y: s * 0.75),
            startRadius: 0,
            endCenter: CGPoint(x: s * 0.25, y: s * 0.75),
            endRadius: s * 0.6,
            options: []
        )
    }
    ctx.restoreGState()

    // ========================================
    // THE "Q" LETTERFORM - Bold, modern
    // ========================================
    let centerX = s * 0.46
    let centerY = s * 0.48
    let outerR = s * 0.28
    let innerR = s * 0.17
    let lineWidth = outerR - innerR

    // Outer circle (white)
    ctx.saveGState()
    ctx.setFillColor(CGColor(red: 1, green: 1, blue: 1, alpha: 1.0))

    // Draw Q as a thick ring
    let outerCircle = CGMutablePath()
    outerCircle.addEllipse(in: CGRect(
        x: centerX - outerR,
        y: centerY - outerR,
        width: outerR * 2,
        height: outerR * 2
    ))

    let innerCircle = CGMutablePath()
    innerCircle.addEllipse(in: CGRect(
        x: centerX - innerR,
        y: centerY - innerR,
        width: innerR * 2,
        height: innerR * 2
    ))

    ctx.addPath(outerCircle)
    ctx.addPath(innerCircle)
    ctx.drawPath(using: .eoFill)
    ctx.restoreGState()

    // Q tail - diagonal slash (bold, extends beyond circle)
    ctx.saveGState()
    ctx.setFillColor(CGColor(red: 1, green: 1, blue: 1, alpha: 1.0))

    let tailWidth = lineWidth * 1.1
    let tailStartX = centerX + innerR * 0.45
    let tailStartY = centerY - innerR * 0.45
    let tailEndX = centerX + outerR * 1.25
    let tailEndY = centerY - outerR * 1.25

    // Calculate perpendicular offset for tail width
    let dx = tailEndX - tailStartX
    let dy = tailEndY - tailStartY
    let len = sqrt(dx * dx + dy * dy)
    let nx = -dy / len * tailWidth / 2
    let ny = dx / len * tailWidth / 2

    let tailPath = CGMutablePath()
    tailPath.move(to: CGPoint(x: tailStartX + nx, y: tailStartY + ny))
    tailPath.addLine(to: CGPoint(x: tailEndX + nx, y: tailEndY + ny))
    tailPath.addLine(to: CGPoint(x: tailEndX - nx, y: tailEndY - ny))
    tailPath.addLine(to: CGPoint(x: tailStartX - nx, y: tailStartY - ny))
    tailPath.closeSubpath()

    ctx.addPath(tailPath)
    ctx.fillPath()
    ctx.restoreGState()

    // ========================================
    // DOCUMENT ACCENT - Small page fold
    // ========================================
    let docX = centerX + outerR * 0.75
    let docY = centerY + outerR * 0.3
    let docW = s * 0.15
    let docH = s * 0.19
    let foldSize = s * 0.05

    ctx.saveGState()
    ctx.setFillColor(CGColor(red: 1, green: 1, blue: 1, alpha: 0.9))

    let docPath = CGMutablePath()
    docPath.move(to: CGPoint(x: docX, y: docY))
    docPath.addLine(to: CGPoint(x: docX + docW - foldSize, y: docY))
    docPath.addLine(to: CGPoint(x: docX + docW, y: docY + foldSize))
    docPath.addLine(to: CGPoint(x: docX + docW, y: docY + docH))
    // Rounded bottom corners
    docPath.addLine(to: CGPoint(x: docX, y: docY + docH))
    docPath.closeSubpath()

    ctx.addPath(docPath)
    ctx.fillPath()

    // Page fold triangle
    ctx.setFillColor(CGColor(red: 0.10, green: 0.32, blue: 0.85, alpha: 0.6))
    let foldPath = CGMutablePath()
    foldPath.move(to: CGPoint(x: docX + docW - foldSize, y: docY))
    foldPath.addLine(to: CGPoint(x: docX + docW - foldSize, y: docY + foldSize))
    foldPath.addLine(to: CGPoint(x: docX + docW, y: docY + foldSize))
    foldPath.closeSubpath()
    ctx.addPath(foldPath)
    ctx.fillPath()

    // Document lines
    ctx.setFillColor(CGColor(red: 0.10, green: 0.32, blue: 0.85, alpha: 0.35))
    let lineY1 = docY + docH * 0.35
    let lineY2 = docY + docH * 0.55
    let lineY3 = docY + docH * 0.75
    let lineH: CGFloat = s * 0.008
    let lineMargin = docW * 0.15

    ctx.fill(CGRect(x: docX + lineMargin, y: lineY1, width: docW * 0.65, height: lineH))
    ctx.fill(CGRect(x: docX + lineMargin, y: lineY2, width: docW * 0.55, height: lineH))
    ctx.fill(CGRect(x: docX + lineMargin, y: lineY3, width: docW * 0.4, height: lineH))

    ctx.restoreGState()

    // ========================================
    // SAVE IMAGE
    // ========================================
    guard let cgImage = ctx.makeImage() else { return }
    let nsImage = NSImage(cgImage: cgImage, size: NSSize(width: size, height: size))
    guard let tiffData = nsImage.tiffRepresentation,
          let bitmap = NSBitmapImageRep(data: tiffData),
          let pngData = bitmap.representation(using: .png, properties: [:]) else { return }

    do {
        try pngData.write(to: URL(fileURLWithPath: outputPath))
        print("Created \(Int(size))x\(Int(size)) icon at \(outputPath)")
    } catch {
        print("Error writing \(outputPath): \(error)")
    }
}

// ========================================
// GENERATE ALL SIZES
// ========================================

let baseDir = "/Users/gokul/Claude/Quanda PDF"

// Master high-res logo
createQuandaLogo(size: 1024, outputPath: "\(baseDir)/QuandaLogo-1024.png")
createQuandaLogo(size: 512, outputPath: "\(baseDir)/QuandaLogo-512.png")
createQuandaLogo(size: 256, outputPath: "\(baseDir)/QuandaLogo-256.png")
createQuandaLogo(size: 128, outputPath: "\(baseDir)/QuandaLogo-128.png")

// Android icons
let androidRes = "\(baseDir)/Android/app/src/main/res"
createQuandaLogo(size: 48, outputPath: "\(androidRes)/mipmap-mdpi/ic_launcher.png")
createQuandaLogo(size: 48, outputPath: "\(androidRes)/mipmap-mdpi/ic_launcher_round.png")
createQuandaLogo(size: 72, outputPath: "\(androidRes)/mipmap-hdpi/ic_launcher.png")
createQuandaLogo(size: 72, outputPath: "\(androidRes)/mipmap-hdpi/ic_launcher_round.png")
createQuandaLogo(size: 96, outputPath: "\(androidRes)/mipmap-xhdpi/ic_launcher.png")
createQuandaLogo(size: 96, outputPath: "\(androidRes)/mipmap-xhdpi/ic_launcher_round.png")
createQuandaLogo(size: 144, outputPath: "\(androidRes)/mipmap-xxhdpi/ic_launcher.png")
createQuandaLogo(size: 144, outputPath: "\(androidRes)/mipmap-xxhdpi/ic_launcher_round.png")
createQuandaLogo(size: 192, outputPath: "\(androidRes)/mipmap-xxxhdpi/ic_launcher.png")
createQuandaLogo(size: 192, outputPath: "\(androidRes)/mipmap-xxxhdpi/ic_launcher_round.png")

// macOS app icon
createQuandaLogo(size: 512, outputPath: "\(baseDir)/macOS/Quanda PDF.app/Contents/Resources/AppIcon.png")

// iOS icons (for reference - actual icon sets need Asset Catalog)
createQuandaLogo(size: 180, outputPath: "\(baseDir)/iOS/AppIcon-180.png")
createQuandaLogo(size: 120, outputPath: "\(baseDir)/iOS/AppIcon-120.png")
createQuandaLogo(size: 167, outputPath: "\(baseDir)/iOS/AppIcon-167.png")
createQuandaLogo(size: 152, outputPath: "\(baseDir)/iOS/AppIcon-152.png")
createQuandaLogo(size: 1024, outputPath: "\(baseDir)/iOS/AppIcon-1024.png")

// Windows icon source
createQuandaLogo(size: 256, outputPath: "\(baseDir)/Windows/QuandaPDF/icon.png")

print("\nAll Quanda logos generated!")
