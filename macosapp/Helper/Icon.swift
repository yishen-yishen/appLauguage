import AppKit
import Foundation

// Use the Android vector itself so launcher and sidebar icons share one source.
let file = URL(fileURLWithPath: "../app/src/main/res/drawable/logo.xml")
let root = try XMLDocument(contentsOf: file).rootElement()!
func attribute(_ node: XMLElement, _ name: String) -> String? {
    node.attribute(forName: "android:" + name)?.stringValue
}
let width = attribute(root, "viewportWidth")!
let height = attribute(root, "viewportHeight")!
let mapping = ["pathData":"d", "fillColor":"fill", "strokeColor":"stroke",
               "strokeWidth":"stroke-width", "strokeLineCap":"stroke-linecap",
               "strokeLineJoin":"stroke-linejoin"]
let paths = root.elements(forName: "path").map { node in
    let attributes = mapping.compactMap { key, value in
        attribute(node, key).map { "\(value)=\"\($0)\"" }
    }
    return "<path " + attributes.joined(separator: " ") + "/>"
}.joined()
let svg = "<svg xmlns=\"http://www.w3.org/2000/svg\" width=\"1024\" height=\"1024\" viewBox=\"0 0 \(width) \(height)\" fill=\"none\">\(paths)</svg>"
guard !paths.isEmpty, let image = NSImage(data: Data(svg.utf8)) else { fatalError("Invalid logo vector") }

for size in [16,32,128,256,512] {
    for density in [1,2] {
        let px = size * density
        let bitmap = NSBitmapImageRep(bitmapDataPlanes: nil, pixelsWide: px, pixelsHigh: px,
            bitsPerSample: 8, samplesPerPixel: 4, hasAlpha: true, isPlanar: false,
            colorSpaceName: .deviceRGB, bytesPerRow: 0, bitsPerPixel: 0)!
        NSGraphicsContext.current = NSGraphicsContext(bitmapImageRep: bitmap)
        image.draw(in: NSRect(x: 0, y: 0, width: px, height: px))
        let suffix = density == 1 ? "" : "@2x"
        try bitmap.representation(using: .png, properties: [:])!.write(
            to: URL(fileURLWithPath: "build/AppIcon.iconset/icon_\(size)x\(size)\(suffix).png"))
    }
}
