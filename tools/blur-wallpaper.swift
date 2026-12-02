// Turns a wallpaper into a background for the layout: scaled to cover 2880×1800 and blurred, so
// the glass cards read as frosted glass and text over them stays readable.
// swift tools/blur-wallpaper.swift <image> <output.jpg> [blur radius, default 20]
import Foundation
import CoreImage
import ImageIO
import UniformTypeIdentifiers

let args = CommandLine.arguments
guard args.count >= 3, let source = CIImage(contentsOf: URL(fileURLWithPath: args[1])) else {
  print("usage: swift tools/blur-wallpaper.swift <image> <output.jpg> [blur radius]")
  exit(1)
}
let radius = args.count > 3 ? Double(args[3]) ?? 20 : 20
let (w, h) = (2880.0, 1800.0)

let scale = max(w / source.extent.width, h / source.extent.height)
let scaled = source.transformed(by: CGAffineTransform(scaleX: scale, y: scale))
let x0 = scaled.extent.minX + (scaled.extent.width - w) / 2
let y0 = scaled.extent.minY + (scaled.extent.height - h) / 2
let image = scaled.clampedToExtent()
  .applyingFilter("CIGaussianBlur", parameters: [kCIInputRadiusKey: radius])
  .cropped(to: CGRect(x: x0, y: y0, width: w, height: h))
  .transformed(by: CGAffineTransform(translationX: -x0, y: -y0))

let cg = CIContext().createCGImage(image, from: image.extent)!
let out = CGImageDestinationCreateWithURL(URL(fileURLWithPath: args[2]) as CFURL, UTType.jpeg.identifier as CFString, 1, nil)!
CGImageDestinationAddImage(out, cg, [kCGImageDestinationLossyCompressionQuality: 0.9] as CFDictionary)
guard CGImageDestinationFinalize(out) else { print("could not write \(args[2])"); exit(1) }
print("wrote \(args[2]) (\(cg.width)×\(cg.height), blur \(Int(radius)))")
