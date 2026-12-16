// Generates every launcher / launch-screen bitmap from the official icon.
//
// Source: docs/Osratouna_Fatha_Bible_v2.pdf, page 1 (cover, top right).
// The PDF draws the icon as vectors: a rounded cream tile and a flat fox
// head authored in a 128-unit box. The geometry and colours below are copied
// from the PDF's page-1 content stream; nothing is redrawn by eye.
//
//   tile   #F7E8DC  rounded square, corner radius 34/105 of its side
//   ears   #BF5629  triangles (20,44)(30,6)(58,34) and (108,44)(98,6)(70,34)
//   head   #E07C3C  M64 24 C96 24 112 50 112 74 C112 100 92 114 64 114
//                   C36 114 16 100 16 74 C16 50 32 24 64 24Z
//   muzzle #FBEFE2  M64 58 C84 58 96 72 96 86 C96 104 80 112 64 112
//                   C48 112 32 104 32 86 C32 72 44 58 64 58Z
//   eyes   #3A2E26  circles r6 at (48,64) and (80,64)
//   nose   #3A2E26  ellipse rx6 ry5 at (64,79)
//   placement: the 128-unit fox box is 0.508 of the tile side, centred on
//   the drawing's centre (64,60).
//
// Usage (macOS, no extra tools):  swift tool/generate_brand_icons.swift
// Re-run after any change; outputs are committed bitmaps.
import AppKit
import CoreGraphics
import Foundation
import ImageIO
import UniformTypeIdentifiers

let root = FileManager.default.currentDirectoryPath

func rgb(_ hex: UInt32) -> CGColor {
  CGColor(srgbRed: CGFloat((hex >> 16) & 0xFF) / 255, green: CGFloat((hex >> 8) & 0xFF) / 255,
          blue: CGFloat(hex & 0xFF) / 255, alpha: 1)
}

let tileColor = rgb(0xF7E8DC)
let earColor = rgb(0xBF5629)
let headColor = rgb(0xE07C3C)
let muzzleColor = rgb(0xFBEFE2)
let inkColor = rgb(0x3A2E26)

/// Official proportions (PDF page 1).
let kCornerRatio: CGFloat = 34.0 / 105.0
let kFoxBoxRatio: CGFloat = (128.0 * 1.30208325) / (105.0 * 3.125) // 0.508

/// Draws the fox (128-unit box, y down) into `ctx`, which is already in
/// y-down coordinates.
func drawFox(_ ctx: CGContext) {
  func tri(_ a: CGPoint, _ b: CGPoint, _ c: CGPoint) {
    ctx.beginPath(); ctx.move(to: a); ctx.addLine(to: b); ctx.addLine(to: c); ctx.closePath(); ctx.fillPath()
  }
  ctx.setFillColor(earColor)
  tri(CGPoint(x: 20, y: 44), CGPoint(x: 30, y: 6), CGPoint(x: 58, y: 34))
  tri(CGPoint(x: 108, y: 44), CGPoint(x: 98, y: 6), CGPoint(x: 70, y: 34))

  ctx.setFillColor(headColor)
  ctx.beginPath()
  ctx.move(to: CGPoint(x: 64, y: 24))
  ctx.addCurve(to: CGPoint(x: 112, y: 74), control1: CGPoint(x: 96, y: 24), control2: CGPoint(x: 112, y: 50))
  ctx.addCurve(to: CGPoint(x: 64, y: 114), control1: CGPoint(x: 112, y: 100), control2: CGPoint(x: 92, y: 114))
  ctx.addCurve(to: CGPoint(x: 16, y: 74), control1: CGPoint(x: 36, y: 114), control2: CGPoint(x: 16, y: 100))
  ctx.addCurve(to: CGPoint(x: 64, y: 24), control1: CGPoint(x: 16, y: 50), control2: CGPoint(x: 32, y: 24))
  ctx.closePath(); ctx.fillPath()

  ctx.setFillColor(muzzleColor)
  ctx.beginPath()
  ctx.move(to: CGPoint(x: 64, y: 58))
  ctx.addCurve(to: CGPoint(x: 96, y: 86), control1: CGPoint(x: 84, y: 58), control2: CGPoint(x: 96, y: 72))
  ctx.addCurve(to: CGPoint(x: 64, y: 112), control1: CGPoint(x: 96, y: 104), control2: CGPoint(x: 80, y: 112))
  ctx.addCurve(to: CGPoint(x: 32, y: 86), control1: CGPoint(x: 48, y: 112), control2: CGPoint(x: 32, y: 104))
  ctx.addCurve(to: CGPoint(x: 64, y: 58), control1: CGPoint(x: 32, y: 72), control2: CGPoint(x: 44, y: 58))
  ctx.closePath(); ctx.fillPath()

  ctx.setFillColor(inkColor)
  ctx.fillEllipse(in: CGRect(x: 42, y: 58, width: 12, height: 12))
  ctx.fillEllipse(in: CGRect(x: 74, y: 58, width: 12, height: 12))
  ctx.fillEllipse(in: CGRect(x: 58, y: 74, width: 12, height: 10))
}

enum Shape { case square, roundedTile }

/// Renders a `px` × `px` bitmap. The tile (square or rounded) spans `tileFrac`
/// of the bitmap, centred; the fox sits on it at the official ratio.
func render(px: Int, shape: Shape, tileFrac: CGFloat = 1, opaque: Bool) -> CGImage {
  let cs = CGColorSpace(name: CGColorSpace.sRGB)!
  let info = opaque ? CGImageAlphaInfo.noneSkipLast.rawValue : CGImageAlphaInfo.premultipliedLast.rawValue
  let ctx = CGContext(data: nil, width: px, height: px, bitsPerComponent: 8, bytesPerRow: 0, space: cs, bitmapInfo: info)!
  ctx.interpolationQuality = .high
  ctx.setAllowsAntialiasing(true)
  ctx.setShouldAntialias(true)
  // y-down coordinates.
  ctx.translateBy(x: 0, y: CGFloat(px)); ctx.scaleBy(x: 1, y: -1)
  let s = CGFloat(px)
  let side = s * tileFrac
  let tile = CGRect(x: (s - side) / 2, y: (s - side) / 2, width: side, height: side)
  ctx.setFillColor(tileColor)
  switch shape {
  case .square:
    ctx.fill(tile)
  case .roundedTile:
    let r = side * kCornerRatio
    ctx.addPath(CGPath(roundedRect: tile, cornerWidth: r, cornerHeight: r, transform: nil))
    ctx.fillPath()
  }
  let k = side * kFoxBoxRatio / 128
  ctx.saveGState()
  ctx.translateBy(x: tile.midX, y: tile.midY)
  ctx.scaleBy(x: k, y: k)
  ctx.translateBy(x: -64, y: -60)
  drawFox(ctx)
  ctx.restoreGState()
  return ctx.makeImage()!
}

func write(_ img: CGImage, _ rel: String) {
  let url = URL(fileURLWithPath: root).appendingPathComponent(rel)
  try? FileManager.default.createDirectory(at: url.deletingLastPathComponent(), withIntermediateDirectories: true)
  let dest = CGImageDestinationCreateWithURL(url as CFURL, UTType.png.identifier as CFString, 1, nil)!
  CGImageDestinationAddImage(dest, img, nil)
  precondition(CGImageDestinationFinalize(dest), "write failed: \(rel)")
  print("wrote \(rel) (\(img.width)px)")
}

// ---------------------------------------------------------------- brand
write(render(px: 1024, shape: .square, opaque: true), "assets/brand/app_icon_1024.png")
write(render(px: 1024, shape: .roundedTile, opaque: false), "assets/brand/app_icon_tile_1024.png")

// ---------------------------------------------------------------- iOS
// Full-bleed and opaque: iOS applies its own rounded mask.
let iosIcon = "ios/Runner/Assets.xcassets/AppIcon.appiconset"
for (pt, scales) in [(20.0, [1, 2, 3]), (29.0, [1, 2, 3]), (40.0, [1, 2, 3]), (60.0, [2, 3]), (76.0, [1, 2]), (83.5, [2])] {
  for sc in scales {
    let name = pt == 83.5 ? "83.5x83.5" : "\(Int(pt))x\(Int(pt))"
    write(render(px: Int(pt * Double(sc)), shape: .square, opaque: true), "\(iosIcon)/Icon-App-\(name)@\(sc)x.png")
  }
}
write(render(px: 1024, shape: .square, opaque: true), "\(iosIcon)/Icon-App-1024x1024@1x.png")

// Launch screen: the rounded tile, 160 pt, transparent corners.
let iosLaunch = "ios/Runner/Assets.xcassets/LaunchImage.imageset"
write(render(px: 160, shape: .roundedTile, opaque: false), "\(iosLaunch)/LaunchImage.png")
write(render(px: 320, shape: .roundedTile, opaque: false), "\(iosLaunch)/LaunchImage@2x.png")
write(render(px: 480, shape: .roundedTile, opaque: false), "\(iosLaunch)/LaunchImage@3x.png")

// ---------------------------------------------------------------- Android
// Legacy launcher (API 24–25): the rounded tile on a 48 dp canvas with the
// standard 2 dp margin. API 26+ uses the adaptive icon (vector XML).
let res = "android/app/src/main/res"
for (dir, scale) in [("mdpi", 1.0), ("hdpi", 1.5), ("xhdpi", 2.0), ("xxhdpi", 3.0), ("xxxhdpi", 4.0)] {
  write(render(px: Int(48 * scale), shape: .roundedTile, tileFrac: 44.0 / 48.0, opaque: false), "\(res)/mipmap-\(dir)/ic_launcher.png")
  // Pre-Android-12 launch window: the same 160 dp tile Flutter starts from.
  write(render(px: Int(160 * scale), shape: .roundedTile, opaque: false), "\(res)/drawable-\(dir)/launch_tile.png")
}
