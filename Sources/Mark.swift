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

func drawIcon(_ g:CGContext,size:CGFloat){
g.scaleBy(x:size/1024,y:size/1024)

let tile = CGPath(roundedRect:CGRect(x:100,y:100,width:824,height:824),cornerWidth:184,cornerHeight:184,transform:nil)
let space = CGColorSpace(name:CGColorSpace.sRGB)!
g.addPath(tile);g.clip()
g.setFillColor(CGColor(gray:0.023,alpha:1));g.fill(CGRect(x:0,y:0,width:1024,height:1024))
func glow(_ x:CGFloat,_ y:CGFloat,_ w:CGFloat,_ h:CGFloat,_ col:CGColor){
 g.saveGState();g.translateBy(x:x,y:y);g.scaleBy(x:w,y:h)
 g.drawRadialGradient(CGGradient(colorsSpace:space,colors:[col,col.copy(alpha:0.48)!,col.copy(alpha:0.1)!,col.copy(alpha:0)!] as CFArray,locations:[0,0.36,0.74,1])!,startCenter:.zero,startRadius:0,endCenter:.zero,endRadius:1,options:[])
 g.restoreGState()
}

glow(510,462,610,480,rgb(0x103F57))
glow(512,410,405,228,rgb(0x17BFB4))
glow(511,405,324,68,rgb(0xCEFFF2))
g.setShadow(offset:.zero,blur:28,color:rgb(0x73F8F4))
g.setLineWidth(36);g.setLineCap(.round);g.setStrokeColor(rgb(0xD6FFFD))
g.move(to:CGPoint(x:238,y:503));g.addCurve(to:CGPoint(x:786,y:503),control1:CGPoint(x:378,y:762),control2:CGPoint(x:646,y:762));g.strokePath()
g.saveGState();g.clip(to:CGRect(x:300,y:412,width:420,height:220))
g.setFillColor(rgb(0xB9FFF1));g.fillEllipse(in:CGRect(x:414,y:374,width:196,height:196));g.restoreGState()
g.setShadow(offset:.zero,blur:0,color:nil)
g.setFillColor(CGColor(gray:0.018,alpha:0.84));g.fill(CGRect(x:0,y:0,width:1024,height:398))
glow(512,400,355,144,rgb(0x158481))
g.setLineWidth(17);g.move(to:CGPoint(x:239,y:400));g.addLine(to:CGPoint(x:785,y:400));g.strokePath()

g.addPath(tile);g.setLineWidth(5);g.setStrokeColor(CGColor(gray:1,alpha:0.23));g.strokePath()
}
