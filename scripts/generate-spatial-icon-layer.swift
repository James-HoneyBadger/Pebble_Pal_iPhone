import AppKit
let n = 1024
let bitmap = NSBitmapImageRep(bitmapDataPlanes:nil,pixelsWide:n,pixelsHigh:n,bitsPerSample:8,samplesPerPixel:4,hasAlpha:true,isPlanar:false,colorSpaceName:.deviceRGB,bytesPerRow:0,bitsPerPixel:0)!
NSGraphicsContext.saveGraphicsState()
NSGraphicsContext.current = NSGraphicsContext(bitmapImageRep:bitmap)
let layer = CommandLine.arguments[1]
if layer == "Back" {
NSColor(calibratedRed:0.12,green:0.43,blue:0.43,alpha:1).setFill()
NSBezierPath(rect:NSRect(x:0,y:0,width:n,height:n)).fill()
} else if layer == "Middle" {
NSColor.black.withAlphaComponent(0.18).setFill()
NSBezierPath(ovalIn:NSRect(x:206,y:188,width:612,height:100)).fill()
} else {
let rock = NSBezierPath()
rock.move(to:NSPoint(x:230,y:290))
rock.curve(to:NSPoint(x:320,y:730),controlPoint1:NSPoint(x:105,y:435),controlPoint2:NSPoint(x:185,y:650))
rock.curve(to:NSPoint(x:730,y:710),controlPoint1:NSPoint(x:430,y:825),controlPoint2:NSPoint(x:645,y:795))
rock.curve(to:NSPoint(x:800,y:320),controlPoint1:NSPoint(x:880,y:600),controlPoint2:NSPoint(x:903,y:402))
rock.curve(to:NSPoint(x:230,y:290),controlPoint1:NSPoint(x:677,y:209),controlPoint2:NSPoint(x:350,y:220))
rock.close()
NSGradient(starting:NSColor(calibratedWhite:0.78,alpha:1),ending:NSColor(calibratedWhite:0.42,alpha:1))!.draw(in:rock,angle: -45)
for x in [390,600] {
 NSColor.white.setFill(); NSBezierPath(ovalIn:NSRect(x:x-51,y:493,width:102,height:102)).fill()
 NSColor(calibratedWhite:0.1,alpha:1).setFill(); NSBezierPath(ovalIn:NSRect(x:x-20,y:513,width:49,height:49)).fill()
}
let smile = NSBezierPath(); smile.move(to:NSPoint(x:445,y:440)); smile.curve(to:NSPoint(x:575,y:440),controlPoint1:NSPoint(x:480,y:365),controlPoint2:NSPoint(x:540,y:365)); smile.lineWidth=19; smile.lineCapStyle = .round
NSColor(calibratedWhite:0.16,alpha:1).setStroke(); smile.stroke()
}
NSGraphicsContext.restoreGraphicsState()
try bitmap.representation(using:.png,properties:[:])!.write(to:URL(fileURLWithPath:CommandLine.arguments[2]))
