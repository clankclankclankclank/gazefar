import Cocoa

enum Theme: String, CaseIterable {
    case auto, dark, light
    var title: String { rawValue.capitalized }
}
/// Builds before 8 stored only the `lightTheme` switch.
var theme = Theme(rawValue:UserDefaults.standard.string(forKey:"theme") ?? "")
    ?? (UserDefaults.standard.bool(forKey:"lightTheme") ? .light : .dark) {
    didSet { UserDefaults.standard.set(theme.rawValue,forKey:"theme") }
}
var light:Bool {
    theme == .light || (theme == .auto && NSApp.effectiveAppearance.bestMatch(from:[.aqua,.darkAqua]) == .aqua)
}
var paper:NSColor { light ? .white : .black }
var ink:NSColor { light ? .black : .white }
var muted:NSColor { NSColor(white:light ? 0.34 : 0.7,alpha:1) }

/// The one color: the iris, the main button and switches that are on.
var accent:NSColor { NSColor(cgColor:rgb(light ? 0x1B5A6E : 0xA8D8E2))! }

/// The logo, live. The iris sinks to the horizon as a break comes closer and rises while you rest.
final class Horizon: NSView {
    var height: CGFloat = 1 { didSet { needsDisplay = true } }
    override func draw(_ dirtyRect:NSRect) {
        let c = NSGraphicsContext.current!.cgContext
        c.scaleBy(x:bounds.width/100,y:bounds.width/100)
        c.translateBy(x:0,y:bounds.height*50/bounds.width-52)
        drawMark(c,line:ink.cgColor,iris:accent.cgColor,height:height)
    }
}

/// San Francisco's wide cut, used only for the name and the countdown.
func wide(_ size:CGFloat,_ weight:NSFont.Weight) -> NSFont {
    let font = NSFont.systemFont(ofSize:size,weight:weight,width:.expanded)
    let digits = font.fontDescriptor.addingAttributes([.featureSettings:[[
        NSFontDescriptor.FeatureKey.typeIdentifier:kNumberSpacingType,
        NSFontDescriptor.FeatureKey.selectorIdentifier:kMonospacedNumbersSelector]]])
    return NSFont(descriptor:digits,size:size) ?? font
}

final class Button: NSButton {
    var primary = false
    var glyph: NSImage?
    override var focusRingMaskBounds: NSRect { bounds }
    override func drawFocusRingMask() { NSBezierPath(roundedRect:bounds,xRadius:8,yRadius:8).fill() }
    override func draw(_ dirtyRect:NSRect) {
        (primary ? accent.withAlphaComponent(isHighlighted ? 0.75 : 1) : ink.withAlphaComponent(isHighlighted ? 0.22 : 0.12)).setFill()
        NSBezierPath(roundedRect:bounds,xRadius:8,yRadius:8).fill()
        if let glyph = glyph?.withSymbolConfiguration(.init(pointSize:12,weight:.semibold).applying(.init(paletteColors:[ink]))) {
            glyph.draw(at:NSPoint(x:(bounds.width-glyph.size.width)/2,y:(bounds.height-glyph.size.height)/2),from:.zero,operation:.sourceOver,fraction:1)
            return
        }
        let text = NSAttributedString(string:title,attributes:[
            .font:NSFont.systemFont(ofSize:13,weight:.medium),
            .foregroundColor:primary ? paper : ink])
        text.draw(at:NSPoint(x:round((bounds.width-text.size().width)/2),y:round((bounds.height-text.size().height)/2)))
    }
}

final class Toggle: NSButton {
    static let track = NSMakeRect(2,4,32,18)
    override var focusRingMaskBounds: NSRect { Toggle.track }
    override func drawFocusRingMask() { NSBezierPath(roundedRect:Toggle.track,xRadius:9,yRadius:9).fill() }
    override func draw(_ dirtyRect:NSRect) {
        let on = state == .on
        (on ? accent : NSColor(white:light ? 0.55 : 0.42,alpha:1)).setFill()
        NSBezierPath(roundedRect:Toggle.track,xRadius:9,yRadius:9).fill()
        paper.setFill()
        NSBezierPath(ovalIn:NSMakeRect(on ? 18 : 4,6,14,14)).fill()
    }
}

func githubImage() -> NSImage {
    let svg = """
    <svg xmlns="http://www.w3.org/2000/svg" width="14" height="14" viewBox="0 0 16 16">
    <path fill="white" d="M8 0C3.58 0 0 3.58 0 8c0 3.54 2.29 6.53 5.47 7.59.4.07.55-.17.55-.38v-1.49c-2.23.48-2.7-.95-2.7-.95-.36-.92-.89-1.16-.89-1.16-.73-.5.05-.49.05-.49.8.06 1.23.83 1.23.83.71 1.22 1.87.87 2.33.67.07-.52.28-.87.51-1.07-1.78-.2-3.64-.89-3.64-3.95 0-.88.31-1.59.82-2.15-.08-.2-.36-1.02.08-2.12 0 0 .67-.22 2.2.82a7.6 7.6 0 0 1 4 0c1.53-1.04 2.2-.82 2.2-.82.44 1.1.16 1.92.08 2.12.51.56.82 1.27.82 2.15 0 3.07-1.87 3.75-3.65 3.95.29.25.54.73.54 1.48v2.18c0 .21.15.46.55.38A8 8 0 0 0 8 0Z"/>
    </svg>
    """
    let image = NSImage(data:Data(svg.utf8)) ?? NSImage(systemSymbolName:"link",accessibilityDescription:"GitHub")!
    image.size = NSSize(width:14,height:14)
    image.isTemplate = true
    return image
}
