// Composites a demo placeholder: a macOS wallpaper (aspect-filled) with the app icon
// centered and softly shadowed. Headless CoreGraphics.
//
//   swift scripts/make-demo.swift <wallpaper> <icon.png> <out.png> [width height]

import CoreGraphics
import Foundation
import ImageIO
import UniformTypeIdentifiers

func load(_ path: String) -> CGImage? {
    guard let src = CGImageSourceCreateWithURL(URL(fileURLWithPath: path) as CFURL, nil) else { return nil }
    return CGImageSourceCreateImageAtIndex(src, 0, nil)
}

let a = CommandLine.arguments
guard a.count >= 4 else { fatalError("usage: make-demo.swift <wallpaper> <icon> <out> [w h]") }
let wallpaperPath = a[1], iconPath = a[2], outPath = a[3]
let W = a.count > 4 ? (Int(a[4]) ?? 1600) : 1600
let H = a.count > 5 ? (Int(a[5]) ?? 1000) : 1000

let cs = CGColorSpace(name: CGColorSpace.sRGB)!
guard let ctx = CGContext(data: nil, width: W, height: H, bitsPerComponent: 8, bytesPerRow: 0,
                          space: cs, bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue) else {
    fatalError("could not create context")
}
ctx.interpolationQuality = .high

let cw = CGFloat(W), ch = CGFloat(H)

// Background wallpaper, aspect-filled (center-cropped).
guard let wall = load(wallpaperPath) else { fatalError("could not load wallpaper: \(wallpaperPath)") }
let iw = CGFloat(wall.width), ih = CGFloat(wall.height)
let scale = max(cw / iw, ch / ih)
let dw = iw * scale, dh = ih * scale
ctx.draw(wall, in: CGRect(x: (cw - dw) / 2, y: (ch - dh) / 2, width: dw, height: dh))

// App icon, centered, with a soft drop shadow so it reads on any wallpaper.
guard let icon = load(iconPath) else { fatalError("could not load icon: \(iconPath)") }
let iconSize: CGFloat = 420
ctx.saveGState()
ctx.setShadow(offset: CGSize(width: 0, height: -16), blur: 44,
              color: CGColor(colorSpace: cs, components: [0, 0, 0, 0.45])!)
ctx.draw(icon, in: CGRect(x: (cw - iconSize) / 2, y: (ch - iconSize) / 2, width: iconSize, height: iconSize))
ctx.restoreGState()

guard let image = ctx.makeImage() else { fatalError("could not render") }
guard let dest = CGImageDestinationCreateWithURL(URL(fileURLWithPath: outPath) as CFURL,
                                                 UTType.png.identifier as CFString, 1, nil) else {
    fatalError("could not create destination")
}
CGImageDestinationAddImage(dest, image, nil)
guard CGImageDestinationFinalize(dest) else { fatalError("could not write PNG") }
print("wrote \(outPath) \(W)x\(H)")
