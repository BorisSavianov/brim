// Draws the app icon: swift Tools/make-icon.swift <output.png>
import AppKit

let size = 1024
let space = CGColorSpace(name: CGColorSpace.sRGB)!
let context = CGContext(data: nil, width: size, height: size, bitsPerComponent: 8, bytesPerRow: 0,
                        space: space, bitmapInfo: CGImageAlphaInfo.noneSkipLast.rawValue)!

func color(_ hex: Int) -> CGColor {
    CGColor(colorSpace: space, components: [CGFloat(hex >> 16 & 0xFF) / 255, CGFloat(hex >> 8 & 0xFF) / 255,
                                            CGFloat(hex & 0xFF) / 255, 1])!
}

context.setFillColor(color(0xF3F4F8))
context.fill(CGRect(x: 0, y: 0, width: size, height: size))

func tank(x: CGFloat, level: CGFloat, phase: CGFloat, top: Int, bottom: Int) {
    let rect = CGRect(x: x, y: 152, width: 330, height: 720)
    context.saveGState()
    context.addPath(CGPath(roundedRect: rect, cornerWidth: 110, cornerHeight: 110, transform: nil))
    context.clip()
    context.setFillColor(color(0xE2E6F1))
    context.fill(rect)
    let surface = rect.minY + rect.height * level
    context.move(to: CGPoint(x: rect.minX, y: rect.minY))
    for step in 0...100 {
        let u = CGFloat(step) / 100
        context.addLine(to: CGPoint(x: rect.minX + rect.width * u, y: surface + sin(u * .pi * 2 + phase) * 30))
    }
    context.addLine(to: CGPoint(x: rect.maxX, y: rect.minY))
    context.closePath()
    context.clip()
    let gradient = CGGradient(colorsSpace: space, colors: [color(bottom), color(top)] as CFArray, locations: [0, 1])!
    context.drawLinearGradient(gradient, start: CGPoint(x: 0, y: rect.minY), end: CGPoint(x: 0, y: surface), options: [.drawsAfterEndLocation])
    context.restoreGState()
}

tank(x: 162, level: 0.56, phase: 0, top: 0xFA6B52, bottom: 0xE93A6E)
tank(x: 532, level: 0.74, phase: .pi, top: 0x568BFF, bottom: 0x5A41DB)

let image = NSBitmapImageRep(cgImage: context.makeImage()!)
try image.representation(using: .png, properties: [:])!.write(to: URL(fileURLWithPath: CommandLine.arguments[1]))
