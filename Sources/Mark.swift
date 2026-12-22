import Cocoa

// The brand is three flat shapes in a 100 × 100 space: an eyelid, an iris and the horizon.
// One drawing serves the icon, the menu bar and the timer.

func rgb(_ hex:Int) -> CGColor {
    CGColor(srgbRed:CGFloat(hex >> 16)/255,green:CGFloat(hex >> 8 & 255)/255,blue:CGFloat(hex & 255)/255,alpha:1)
}

/// `height` moves the iris from the eyelid (1) to half set on the horizon (0). The logo sits at 0.65.
func drawMark(_ c:CGContext,line:CGColor,iris:CGColor,height:CGFloat = 0.65) {
    c.setStrokeColor(line)
    c.setLineWidth(8)
    c.setLineCap(.round)
    c.move(to:CGPoint(x:8,y:46))
    c.addCurve(to:CGPoint(x:92,y:46),control1:CGPoint(x:30,y:88),control2:CGPoint(x:70,y:88))
    c.move(to:CGPoint(x:8,y:26))
    c.addLine(to:CGPoint(x:92,y:26))
    c.strokePath()
    c.saveGState()
    c.clip(to:CGRect(x:0,y:34,width:100,height:66))
    c.setFillColor(iris)
    c.fillEllipse(in:CGRect(x:38,y:22+24*min(1,max(0,height)),width:24,height:24))
    c.restoreGState()
}

/// One color, for the menu bar and the panel header.
func mark(_ size:CGFloat) -> NSImage {
    let image = NSImage(size:NSMakeSize(size,size),flipped:false) { _ in
        let c = NSGraphicsContext.current!.cgContext
        c.scaleBy(x:size/100,y:size/100)
        drawMark(c,line:CGColor(gray:0,alpha:1),iris:CGColor(gray:0,alpha:1))
        return true
    }
    image.isTemplate = true
    return image
}

func drawIcon(_ c:CGContext,size:CGFloat) {
    c.saveGState()
    c.scaleBy(x:size/100,y:size/100)
    c.addPath(CGPath(roundedRect:CGRect(x:9.8,y:9.8,width:80.4,height:80.4),cornerWidth:18.2,cornerHeight:18.2,transform:nil))
    c.setFillColor(CGColor(gray:0,alpha:1))
    c.fillPath()
    c.translateBy(x:50,y:50)
    c.scaleBy(x:0.52,y:0.52)
    c.translateBy(x:-50,y:-52)
    drawMark(c,line:CGColor(gray:1,alpha:1),iris:rgb(0xA8D8E2))
    c.restoreGState()
}
