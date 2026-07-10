// Renders the Aloft app icon (concept: a window lifted above a faint stack) to a PNG,
// entirely with CoreGraphics so it runs headless (no AppKit / run loop).
//
//   swift scripts/make-icon.swift [size] [outPath]
//
// Design: rounded-square (macOS squircle metrics) with a sky-blue → indigo gradient,
// two faint white windows behind, and one crisp white window floating in front with a
// soft drop shadow.

import CoreGraphics
import Foundation
import ImageIO
import UniformTypeIdentifiers

let size = CommandLine.arguments.count > 1 ? (Int(CommandLine.arguments[1]) ?? 1024) : 1024
let outPath = CommandLine.arguments.count > 2 ? CommandLine.arguments[2] : "icon.png"

let dim = CGFloat(size)
let s = dim / 1024.0
let cs = CGColorSpace(name: CGColorSpace.sRGB)!

func c(_ r: CGFloat, _ g: CGFloat, _ b: CGFloat, _ a: CGFloat = 1) -> CGColor {
    CGColor(colorSpace: cs, components: [r / 255, g / 255, b / 255, a])!
}
func rr(_ rect: CGRect, _ radius: CGFloat) -> CGPath {
    CGPath(roundedRect: rect, cornerWidth: radius, cornerHeight: radius, transform: nil)
}
func win(_ cx: CGFloat, _ cy: CGFloat, _ w: CGFloat, _ h: CGFloat) -> CGRect {
    CGRect(x: (cx - w / 2) * s, y: (cy - h / 2) * s, width: w * s, height: h * s)
}

guard let ctx = CGContext(data: nil, width: size, height: size, bitsPerComponent: 8,
                          bytesPerRow: 0, space: cs,
                          bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue) else {
    fatalError("could not create context")
}
ctx.interpolationQuality = .high

// Squircle body (Big Sur icon metrics: ~100px margin at 1024, radius ~186).
let margin: CGFloat = 100 * s
let body = CGRect(x: margin, y: margin, width: dim - 2 * margin, height: dim - 2 * margin)
let bodyRadius: CGFloat = 186 * s

// Soft outer shadow beneath the squircle.
ctx.saveGState()
ctx.setShadow(offset: CGSize(width: 0, height: -22 * s), blur: 40 * s, color: c(0, 0, 0, 0.28))
ctx.addPath(rr(body, bodyRadius))
ctx.setFillColor(c(0, 0, 0))
ctx.fillPath()
ctx.restoreGState()

// Gradient fill (sky-blue → indigo), clipped to the body, plus a top highlight.
ctx.saveGState()
ctx.addPath(rr(body, bodyRadius))
ctx.clip()
let grad = CGGradient(colorsSpace: cs,
                      colors: [c(86, 171, 255), c(70, 88, 226), c(58, 42, 180)] as CFArray,
                      locations: [0, 0.58, 1])!
ctx.drawLinearGradient(grad, start: CGPoint(x: 512 * s, y: body.maxY),
                       end: CGPoint(x: 512 * s, y: body.minY), options: [])
let hi = CGGradient(colorsSpace: cs,
                    colors: [c(255, 255, 255, 0.22), c(255, 255, 255, 0)] as CFArray,
                    locations: [0, 1])!
ctx.drawLinearGradient(hi, start: CGPoint(x: 512 * s, y: body.maxY),
                       end: CGPoint(x: 512 * s, y: body.maxY - 360 * s), options: [])
ctx.restoreGState()

let winRadius: CGFloat = 30 * s

// Faint windows behind (the "stack"), clipped to the body so they don't spill out.
ctx.saveGState()
ctx.addPath(rr(body, bodyRadius))
ctx.clip()
ctx.addPath(rr(win(444, 600, 360, 286), winRadius)); ctx.setFillColor(c(255, 255, 255, 0.28)); ctx.fillPath()
ctx.addPath(rr(win(476, 566, 384, 300), winRadius)); ctx.setFillColor(c(255, 255, 255, 0.50)); ctx.fillPath()
ctx.restoreGState()

// Front window with a soft drop shadow (the "floating" cue).
let front = win(512, 512, 432, 340)
ctx.saveGState()
ctx.setShadow(offset: CGSize(width: 0, height: -20 * s), blur: 34 * s, color: c(0, 0, 0, 0.40))
ctx.addPath(rr(front, winRadius))
ctx.setFillColor(c(255, 255, 255))
ctx.fillPath()
ctx.restoreGState()

// Title bar + three dots, clipped to the front window's rounded shape.
let barH: CGFloat = 62 * s
ctx.saveGState()
ctx.addPath(rr(front, winRadius))
ctx.clip()
ctx.setFillColor(c(238, 240, 244))
ctx.fill(CGRect(x: front.minX, y: front.maxY - barH, width: front.width, height: barH))
ctx.setFillColor(c(208, 213, 221))
ctx.fill(CGRect(x: front.minX, y: front.maxY - barH, width: front.width, height: 2 * s))
ctx.restoreGState()

let dotR: CGFloat = 11 * s
let dotY = front.maxY - barH / 2
for (i, dc) in [c(255, 95, 87), c(254, 188, 46), c(40, 200, 64)].enumerated() {
    let cx = front.minX + 36 * s + CGFloat(i) * 42 * s
    ctx.setFillColor(dc)
    ctx.fillEllipse(in: CGRect(x: cx - dotR, y: dotY - dotR, width: 2 * dotR, height: 2 * dotR))
}

guard let image = ctx.makeImage() else { fatalError("could not render image") }
let url = URL(fileURLWithPath: outPath)
guard let dest = CGImageDestinationCreateWithURL(url as CFURL, UTType.png.identifier as CFString, 1, nil) else {
    fatalError("could not create destination")
}
CGImageDestinationAddImage(dest, image, nil)
guard CGImageDestinationFinalize(dest) else { fatalError("could not write PNG") }
print("wrote \(outPath) @ \(size)px")
