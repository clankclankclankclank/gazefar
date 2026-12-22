import Cocoa
import ImageIO
for n in [16,32,128,256,512] {
    for scale in 1...2 {
        let s = n*scale
        let ctx = CGContext(data:nil,width:s,height:s,bitsPerComponent:8,bytesPerRow:0,space:CGColorSpace(name:CGColorSpace.sRGB)!,bitmapInfo:CGImageAlphaInfo.premultipliedLast.rawValue)!
        drawIcon(ctx,size:CGFloat(s))
        let name = "icon_\(n)x\(n)" + (scale == 2 ? "@2x" : "") + ".png"
        let url = URL(fileURLWithPath:CommandLine.arguments[1]).appendingPathComponent(name)
        let dest = CGImageDestinationCreateWithURL(url as CFURL,"public.png" as CFString,1,nil)!
        CGImageDestinationAddImage(dest,ctx.makeImage()!,nil)
        precondition(CGImageDestinationFinalize(dest))
    }
}
