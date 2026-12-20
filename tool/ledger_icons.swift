// Run from the repository root on macOS: swift tool/ledger_icons.swift
import CoreGraphics
import Foundation
import ImageIO

func render(_ size: Int, to path: String) {
    let space = CGColorSpaceCreateDeviceRGB()
    let ctx = CGContext(data: nil, width: size, height: size, bitsPerComponent: 8,
                        bytesPerRow: 0, space: space,
                        bitmapInfo: CGImageAlphaInfo.noneSkipLast.rawValue)!
    let scale = CGFloat(size) / 1024
    ctx.scaleBy(x: scale, y: scale)
    let blue = CGColor(red: 0, green: 0.39, blue: 0.92, alpha: 1)
    let light = CGColor(red: 0.13, green: 0.67, blue: 1, alpha: 1)
    let gradient = CGGradient(colorsSpace: space, colors: [light, blue] as CFArray, locations: nil)!
    ctx.drawLinearGradient(gradient, start: CGPoint(x: 260, y: 1024),
                           end: CGPoint(x: 764, y: 0), options: [.drawsBeforeStartLocation, .drawsAfterEndLocation])
    func capsule(_ x: CGFloat, _ y: CGFloat, _ width: CGFloat, _ height: CGFloat,
                 _ radius: CGFloat, _ color: CGColor) {
        ctx.setFillColor(color)
        ctx.addPath(CGPath(roundedRect: CGRect(x: x, y: y, width: width, height: height),
                           cornerWidth: radius, cornerHeight: radius, transform: nil))
        ctx.fillPath()
    }
    let white = CGColor(gray: 1, alpha: 1)
    capsule(237, 176, 582, 672, 106, white)
    for y: CGFloat in [352, 512, 672] {
        capsule(191, y - 27, 136, 54, 27, light)
        capsule(169, y - 19, 145, 38, 19, white)
    }
    // Paired income and expense marks.
    capsule(395, 590, 121, 42, 21, blue)
    capsule(435, 551, 42, 121, 21, blue)
    capsule(565, 590, 140, 42, 21, blue)
    capsule(395, 392, 121, 42, 21, blue)
    capsule(565, 392, 140, 42, 21, blue)
    let url = URL(fileURLWithPath: path)
    let output = CGImageDestinationCreateWithURL(url as CFURL, "public.png" as CFString, 1, nil)!
    CGImageDestinationAddImage(output, ctx.makeImage()!, nil)
    precondition(CGImageDestinationFinalize(output))
}

render(1024, to: "ios/Runner/Assets.xcassets/AppIcon.appiconset/Ledger.png")
for (density, size) in ["mdpi": 48, "hdpi": 72, "xhdpi": 96, "xxhdpi": 144, "xxxhdpi": 192] {
    render(size, to: "android/app/src/main/res/mipmap-\(density)/ic_launcher.png")
}
