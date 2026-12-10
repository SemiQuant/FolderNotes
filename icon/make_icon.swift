// Draws the FolderNotes app icon at 1024x1024. Run: swift make_icon.swift out.png
import AppKit

let S: CGFloat = 1024
let img = NSImage(size: NSSize(width: S, height: S))
img.lockFocus()
let ctx = NSGraphicsContext.current!.cgContext

func color(_ hex: UInt32, _ a: CGFloat = 1) -> NSColor {
    NSColor(srgbRed: CGFloat((hex >> 16) & 0xff) / 255, green: CGFloat((hex >> 8) & 0xff) / 255, blue: CGFloat(hex & 0xff) / 255, alpha: a)
}

// Background tile (Apple icon grid: 824 pt tile centered, ~185 pt corner radius).
let tile = NSRect(x: 100, y: 100, width: 824, height: 824)
let tilePath = NSBezierPath(roundedRect: tile, xRadius: 185, yRadius: 185)
ctx.saveGState()
let shadow = NSShadow(); shadow.shadowColor = color(0x000000, 0.28); shadow.shadowBlurRadius = 28; shadow.shadowOffset = NSSize(width: 0, height: -12)
shadow.set()
color(0x1E3A5F).setFill(); tilePath.fill()
ctx.restoreGState()
NSGradient(colors: [color(0x2B4C7E), color(0x15253F)])!.draw(in: tilePath, angle: -90)

// Folder: back panel with tab, then front panel.
let back = NSBezierPath()
back.move(to: NSPoint(x: 220, y: 300))
back.line(to: NSPoint(x: 220, y: 640))
back.appendArc(withCenter: NSPoint(x: 260, y: 640), radius: 40, startAngle: 180, endAngle: 90, clockwise: true)
back.line(to: NSPoint(x: 410, y: 680))
back.curve(to: NSPoint(x: 470, y: 640), controlPoint1: NSPoint(x: 440, y: 680), controlPoint2: NSPoint(x: 445, y: 640))
back.line(to: NSPoint(x: 764, y: 640))
back.appendArc(withCenter: NSPoint(x: 764, y: 600), radius: 40, startAngle: 90, endAngle: 0, clockwise: true)
back.line(to: NSPoint(x: 804, y: 300))
back.close()
NSGradient(colors: [color(0x4DA3F5), color(0x2F7FD8)])!.draw(in: back, angle: -90)

let front = NSBezierPath(roundedRect: NSRect(x: 220, y: 260, width: 584, height: 350), xRadius: 40, yRadius: 40)
NSGradient(colors: [color(0x8CCBFF), color(0x5AAEF7)])!.draw(in: front, angle: -90)
color(0xFFFFFF, 0.35).setStroke(); let hl = NSBezierPath(); hl.move(to: NSPoint(x: 262, y: 598)); hl.line(to: NSPoint(x: 762, y: 598)); hl.lineWidth = 6; hl.stroke()

// Speech bubble hovering over the folder's top-right corner, like the hover card.
let bubbleRect = NSRect(x: 470, y: 560, width: 380, height: 250)
let bubble = NSBezierPath(roundedRect: bubbleRect, xRadius: 56, yRadius: 56)
let tail = NSBezierPath()
tail.move(to: NSPoint(x: 540, y: 575)); tail.line(to: NSPoint(x: 500, y: 505)); tail.line(to: NSPoint(x: 620, y: 568)); tail.close()
bubble.append(tail)
ctx.saveGState()
let bs = NSShadow(); bs.shadowColor = color(0x000000, 0.35); bs.shadowBlurRadius = 30; bs.shadowOffset = NSSize(width: 0, height: -10); bs.set()
color(0xFFFFFF).setFill(); bubble.fill()
ctx.restoreGState()
color(0xFFFFFF).setFill(); bubble.fill()

// Text lines in the bubble.
for (i, w) in [250.0, 300.0, 190.0].enumerated() {
    let y = 750 - CGFloat(i) * 62
    let line = NSBezierPath(roundedRect: NSRect(x: 520, y: y - 14, width: w, height: 28), xRadius: 14, yRadius: 14)
    (i == 0 ? color(0x2F7FD8) : color(0xB8C7DA)).setFill(); line.fill()
}

img.unlockFocus()
let rep = NSBitmapImageRep(data: img.tiffRepresentation!)!
try! rep.representation(using: .png, properties: [:])!.write(to: URL(fileURLWithPath: CommandLine.arguments[1]))
