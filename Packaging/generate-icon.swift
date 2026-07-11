import AppKit
import Foundation

guard CommandLine.arguments.count == 2 else {
    fputs("usage: generate-icon.swift OUTPUT_PNG\n", stderr)
    exit(2)
}

let size = NSSize(width: 1024, height: 1024)
let image = NSImage(size: size)
image.lockFocus()

NSColor.clear.setFill()
NSRect(origin: .zero, size: size).fill()

let tileRect = NSRect(x: 76, y: 76, width: 872, height: 872)
let tile = NSBezierPath(roundedRect: tileRect, xRadius: 210, yRadius: 210)
NSColor(red: 0.88, green: 0.23, blue: 0.20, alpha: 1).setFill()
tile.fill()

let dial = NSBezierPath(ovalIn: NSRect(x: 245, y: 225, width: 534, height: 534))
dial.lineWidth = 72
dial.lineCapStyle = .round
NSColor.white.withAlphaComponent(0.94).setStroke()
dial.stroke()

let hand = NSBezierPath()
hand.move(to: NSPoint(x: 512, y: 492))
hand.line(to: NSPoint(x: 512, y: 650))
hand.line(to: NSPoint(x: 620, y: 575))
hand.lineWidth = 54
hand.lineCapStyle = .round
hand.lineJoinStyle = .round
NSColor.white.setStroke()
hand.stroke()

let stem = NSBezierPath()
stem.move(to: NSPoint(x: 512, y: 764))
stem.line(to: NSPoint(x: 512, y: 830))
stem.lineWidth = 42
stem.lineCapStyle = .round
NSColor(red: 0.11, green: 0.43, blue: 0.31, alpha: 1).setStroke()
stem.stroke()

let leaf = NSBezierPath()
leaf.move(to: NSPoint(x: 515, y: 812))
leaf.curve(
    to: NSPoint(x: 650, y: 828),
    controlPoint1: NSPoint(x: 560, y: 875),
    controlPoint2: NSPoint(x: 625, y: 867)
)
leaf.curve(
    to: NSPoint(x: 515, y: 812),
    controlPoint1: NSPoint(x: 610, y: 790),
    controlPoint2: NSPoint(x: 555, y: 788)
)
NSColor(red: 0.14, green: 0.55, blue: 0.39, alpha: 1).setFill()
leaf.fill()

image.unlockFocus()

guard
    let tiff = image.tiffRepresentation,
    let bitmap = NSBitmapImageRep(data: tiff),
    let png = bitmap.representation(using: .png, properties: [:])
else {
    fputs("failed to render app icon\n", stderr)
    exit(1)
}

try png.write(to: URL(fileURLWithPath: CommandLine.arguments[1]), options: .atomic)
