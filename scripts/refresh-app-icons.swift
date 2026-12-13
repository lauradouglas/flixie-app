// Refresh only the default F launcher/store artwork from its editable SVG.
// Run from the repository root: swift scripts/refresh-app-icons.swift
import Foundation
import CoreGraphics
import ImageIO
import UniformTypeIdentifiers

let root = URL(fileURLWithPath: FileManager.default.currentDirectoryPath)
let source = root.appendingPathComponent("assets/brand/app-icon.svg")
let svg = try String(contentsOf: source, encoding: .utf8)

func matches(_ pattern: String, in text: String) -> [String] {
    let regex = try! NSRegularExpression(pattern: pattern)
    let range = NSRange(text.startIndex..., in: text)
    return regex.matches(in: text, range: range).map {
        String(text[Range($0.range(at: $0.numberOfRanges > 1 ? 1 : 0), in: text)!])
    }
}

func colour(_ value: String) -> CGColor {
    let hex = UInt32(value.dropFirst(), radix: 16)!
    return CGColor(srgbRed: Double((hex >> 16) & 255) / 255,
                   green: Double((hex >> 8) & 255) / 255,
                   blue: Double(hex & 255) / 255, alpha: 1)
}

let gradientTag = matches("(<linearGradient[^>]+>)", in: svg).first!
let gradientBody = matches("<linearGradient[^>]+>(.*?)</linearGradient>", in: svg).first!
let stopTags = matches("(<stop[^>]+/>)", in: gradientBody)
let backgroundColours = stopTags.map { matches("stop-color=\"(#[0-9A-Fa-f]{6})\"", in: $0).first! }
let locations = stopTags.map { CGFloat(Double(matches("offset=\"([0-9.]+)%\"", in: $0).first!)! / 100) }
func coordinate(_ name: String) -> CGFloat {
    CGFloat(Double(matches("\(name)=\"([0-9.]+)\"", in: gradientTag).first!)!)
}
let gradientStart = CGPoint(x: coordinate("x1"), y: coordinate("y1"))
let gradientEnd = CGPoint(x: coordinate("x2"), y: coordinate("y2"))
let foreground = matches("<g[^>]+fill=\"(#[0-9A-Fa-f]{6})\"", in: svg).first!
let paths = matches("<path[^>]+d=\"([^\"]+)\"", in: svg).map { d -> CGPath in
    let tokens = matches("[MLQZ]|-?[0-9]+(?:\\.[0-9]+)?", in: d)
    let path = CGMutablePath()
    var i = 0
    func number() -> CGFloat {
        defer { i += 1 }
        return CGFloat(Double(tokens[i])!)
    }
    while i < tokens.count {
        let command = tokens[i]; i += 1
        switch command {
        case "M": path.move(to: CGPoint(x: number(), y: number()))
        case "L": path.addLine(to: CGPoint(x: number(), y: number()))
        case "Q":
            let control = CGPoint(x: number(), y: number())
            let end = CGPoint(x: number(), y: number())
            path.addQuadCurve(to: end, control: control)
        case "Z": path.closeSubpath()
        default: fatalError("Unsupported SVG path command: \(command)")
        }
    }
    return path
}
precondition(paths.count == 2 && svg.contains("translate(-1 0)"),
             "Review renderer if the official F geometry changes")
let theme = try String(contentsOf: root.appendingPathComponent("lib/app/theme/app_theme.dart"), encoding: .utf8)
precondition(theme.contains("background = Color(0xFF\(foreground.dropFirst()))"),
             "The vivid-purple icon's F must match FlixieColors.background")
precondition(backgroundColours.count == 3 && locations == [0, 0.52, 1],
             "Review renderer if the selected gradient changes")

func image(_ path: String) throws -> CGImage {
    let url = root.appendingPathComponent(path)
    guard let input = CGImageSourceCreateWithURL(url as CFURL, nil),
          let image = CGImageSourceCreateImageAtIndex(input, 0, nil) else {
        throw NSError(domain: "FlixieIcons", code: 1, userInfo: [NSLocalizedDescriptionKey: path])
    }
    return image
}

var written: [String] = []
func render(_ path: String, size: Int, round: Bool = false) throws {
    let info = round ? CGImageAlphaInfo.premultipliedLast : CGImageAlphaInfo.noneSkipLast
    let context = CGContext(data: nil, width: size, height: size, bitsPerComponent: 8,
                            bytesPerRow: size * 4, space: CGColorSpace(name: CGColorSpace.sRGB)!,
                            bitmapInfo: info.rawValue | CGBitmapInfo.byteOrder32Big.rawValue)!
    context.setShouldAntialias(true)
    context.translateBy(x: 0, y: CGFloat(size))
    context.scaleBy(x: CGFloat(size) / 100, y: -CGFloat(size) / 100)
    if round { context.addEllipse(in: CGRect(x: 0, y: 0, width: 100, height: 100)); context.clip() }
    let gradient = CGGradient(colorsSpace: CGColorSpace(name: CGColorSpace.sRGB)!,
                              colors: backgroundColours.map(colour) as CFArray,
                              locations: locations)!
    context.drawLinearGradient(gradient, start: gradientStart, end: gradientEnd,
                               options: [.drawsBeforeStartLocation, .drawsAfterEndLocation])
    context.translateBy(x: -1, y: 0)
    context.setFillColor(colour(foreground))
    for path in paths { context.addPath(path); context.fillPath() }
    let url = root.appendingPathComponent(path)
    try FileManager.default.createDirectory(at: url.deletingLastPathComponent(), withIntermediateDirectories: true)
    let destination = CGImageDestinationCreateWithURL(url as CFURL, UTType.png.identifier as CFString, 1, nil)!
    CGImageDestinationAddImage(destination, context.makeImage()!, nil)
    precondition(CGImageDestinationFinalize(destination), "PNG export failed: \(path)")
    let output = try image(path)
    precondition(output.width == size && output.height == size)
    if !round { precondition(output.alphaInfo == .none || output.alphaInfo == .noneSkipLast || output.alphaInfo == .noneSkipFirst) }
    written.append(path)
}

try render("assets/icon/flixie_icon_1024.png", size: 1024)
let apple = "ios/Runner/Assets.xcassets/AppIcon.appiconset"
for name in try FileManager.default.contentsOfDirectory(atPath: root.appendingPathComponent(apple).path).sorted() {
    guard name.hasSuffix(".png"), name.hasPrefix("Icon-App-") || name == "after-hours-default-1024.png" || name == "after-hours-dark-1024.png" else { continue }
    let path = "\(apple)/\(name)"
    try render(path, size: try image(path).width)
}
for density in ["ldpi", "mdpi", "hdpi", "xhdpi", "xxhdpi", "xxxhdpi"] {
    for name in ["launcher_icon.png", "launcher_icon_round.png"] {
        let path = "android/app/src/main/res/mipmap-\(density)/\(name)"
        try render(path, size: try image(path).width, round: name.contains("round"))
    }
}
// Android adaptive icons keep their separate foreground and themed silhouette.
// A full-bleed vector background reproduces the exact SVG gradient stops.
let androidGradientStops = zip(backgroundColours, locations).map {
    "        <item android:offset=\"\($0.1)\" android:color=\"\($0.0)\"/>"
}.joined(separator: "\n")
let androidBackground = """
<?xml version="1.0" encoding="utf-8"?>
<vector xmlns:android="http://schemas.android.com/apk/res/android" xmlns:aapt="http://schemas.android.com/aapt" android:width="108dp" android:height="108dp" android:viewportWidth="100" android:viewportHeight="100">
  <path android:pathData="M0,0 L100,0 L100,100 L0,100 Z">
    <aapt:attr name="android:fillColor">
      <gradient android:type="linear" android:startX="\(gradientStart.x)" android:startY="\(gradientStart.y)" android:endX="\(gradientEnd.x)" android:endY="\(gradientEnd.y)" android:tileMode="clamp">
\(androidGradientStops)
      </gradient>
    </aapt:attr>
  </path>
</vector>

"""
try androidBackground.write(to: root.appendingPathComponent("android/app/src/main/res/drawable/after_hours_background.xml"), atomically: true, encoding: .utf8)
let colours = root.appendingPathComponent("android/app/src/main/res/values/after_hours_colors.xml")
try "<?xml version=\"1.0\" encoding=\"utf-8\"?>\n<resources><color name=\"after_hours_background\">\(backgroundColours[1])</color></resources>\n".write(to: colours, atomically: true, encoding: .utf8)
let androidForeground = root.appendingPathComponent("android/app/src/main/res/drawable/after_hours_foreground.xml")
let originalForeground = try String(contentsOf: androidForeground, encoding: .utf8)
let recolouredForeground = try NSRegularExpression(pattern: "android:fillColor=\"#[0-9A-Fa-f]{6}\"")
    .stringByReplacingMatches(in: originalForeground, range: NSRange(originalForeground.startIndex..., in: originalForeground), withTemplate: "android:fillColor=\"\(foreground)\"")
try recolouredForeground.write(to: androidForeground, atomically: true, encoding: .utf8)
let exports = "output/flixie-vivid-purple-app-icons-2026-11-14"
try render("\(exports)/apple-app-store-1024.png", size: 1024)
try render("\(exports)/google-play-512.png", size: 512)
let report: [String: Any] = ["background_gradient": backgroundColours, "gradient_locations": locations, "foreground": foreground, "files": written,
                           "source": "assets/brand/app-icon.svg", "geometry": "Unchanged official F SVG paths",
                           "selected_concept": "A · Vivid purple", "preserved": ["iOS tinted appearance", "alternate Pip icons", "Android monochrome foreground", "splash artwork"]]
try JSONSerialization.data(withJSONObject: report, options: [.prettyPrinted, .sortedKeys]).write(to: root.appendingPathComponent("\(exports)/manifest.json"))
print("Refreshed and verified \(written.count) vivid-purple icon PNGs; foreground \(foreground).")
