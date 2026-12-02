// Draws backgrounds/tokyo-glass.jpg: a Tokyo Night (Moon) gradient with a few soft glows.
// swift tools/tokyo-glass-bg.swift backgrounds/tokyo-glass.jpg
import Foundation
import CoreImage
import ImageIO
import UniformTypeIdentifiers

let out = CommandLine.arguments.count > 1 ? CommandLine.arguments[1] : "tokyo-glass.jpg"
let (w, h) = (2880.0, 1800.0)
let rect = CGRect(x: 0, y: 0, width: w, height: h)
func rgb(_ hex: Int, _ a: Double = 1) -> CIColor {
  CIColor(red: Double((hex >> 16) & 255) / 255, green: Double((hex >> 8) & 255) / 255, blue: Double(hex & 255) / 255, alpha: a)
}

var image = CIImage(color: rgb(0x16161e)).cropped(to: rect)
let gradient = CIFilter(name: "CILinearGradient", parameters: [
  "inputPoint0": CIVector(x: 0, y: h), "inputColor0": rgb(0x1e2030),
  "inputPoint1": CIVector(x: w, y: 0), "inputColor1": rgb(0x131420),
])!.outputImage!.cropped(to: rect)
image = gradient.composited(over: image)

// (color, alpha, centre x, centre y as shares of the image, radius as a share of its width)
let glows: [(Int, Double, Double, Double, Double)] = [
  (0x82aaff, 0.30, 0.18, 0.82, 0.42),
  (0xc099ff, 0.22, 0.86, 0.70, 0.36),
  (0x86e1fc, 0.14, 0.62, 0.12, 0.40),
  (0xff966c, 0.07, 0.95, 0.05, 0.25),
]
for (hex, alpha, x, y, r) in glows {
  let glow = CIFilter(name: "CIRadialGradient", parameters: [
    "inputCenter": CIVector(x: w * x, y: h * y), "inputRadius0": 0, "inputRadius1": w * r,
    "inputColor0": rgb(hex, alpha), "inputColor1": rgb(hex, 0),
  ])!.outputImage!.cropped(to: rect)
  image = glow.composited(over: image)
}
// A little grain keeps the gradient from banding on wide screens.
let noise = CIFilter(name: "CIRandomGenerator")!.outputImage!.cropped(to: rect)
  .applyingFilter("CIColorMatrix", parameters: ["inputAVector": CIVector(x: 0, y: 0, z: 0, w: 0.035)])
image = noise.composited(over: image).cropped(to: rect)

let ctx = CIContext()
let cg = ctx.createCGImage(image, from: rect)!
let dest = CGImageDestinationCreateWithURL(URL(fileURLWithPath: out) as CFURL, UTType.jpeg.identifier as CFString, 1, nil)!
CGImageDestinationAddImage(dest, cg, [kCGImageDestinationLossyCompressionQuality: 0.92] as CFDictionary)
CGImageDestinationFinalize(dest)
