import AppKit
let image = NSImage(size: NSSize(width: 1024, height: 1024), flipped: false) { _ in
    NSColor.systemTeal.setFill()
    NSBezierPath(roundedRect: NSRect(x: 100, y: 100, width: 824, height: 824), xRadius: 185, yRadius: 185).fill()
    let style = NSImage.SymbolConfiguration(pointSize: 420, weight: .medium)
        .applying(.init(paletteColors: [.white]))
    if let s = NSImage(systemSymbolName: "sdcard.fill", accessibilityDescription: nil)?.withSymbolConfiguration(style) {
        s.draw(at: NSPoint(x: 512 - s.size.width / 2, y: 512 - s.size.height / 2), from: .zero, operation: .sourceOver, fraction: 1)
    }
    return true
}
let rep = NSBitmapImageRep(data: image.tiffRepresentation!)!
try! rep.representation(using: .png, properties: [:])!.write(to: URL(fileURLWithPath: "icon.png"))
