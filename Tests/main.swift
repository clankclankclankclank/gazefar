import Cocoa
import SwiftUI

// Drives the real app silently with its own preferences. Pass a folder to refresh the previews.
setbuf(stdout,nil)
let previews = CommandLine.arguments.dropFirst().first
let domain = ProcessInfo.processInfo.processName
UserDefaults.standard.removePersistentDomain(forName:domain)
#if HEADLESS
final class MockItem {
    let button:NSStatusBarButton? = NSStatusBarButton(frame:.zero)
}
#endif
NSApplication.shared.setActivationPolicy(.accessory)
NSApp.finishLaunching()
let app = App()
app.applicationDidFinishLaunching(Notification(name:NSApplication.didFinishLaunchingNotification))

func check(_ ok:Bool,_ what:String,line:Int = #line) {
    guard !ok else { print("ok   "+what); return }
    print("FAIL line \(line): "+what)
    UserDefaults.standard.removePersistentDomain(forName:domain)
    exit(1)
}
func spin(_ seconds:Double) { RunLoop.main.run(until:Date(timeIntervalSinceNow:seconds)) }
func near(_ a:Double,_ b:Double) -> Bool { abs(a-b) < 2 }
var left: Double { app.deadline.timeIntervalSinceNow }
func buttons() -> [NSButton] { app.view.subviews.compactMap { $0 as? NSButton } }
func press(_ name:String) {
    guard let b = buttons().first(where:{ $0.title == name || $0.accessibilityLabel() == name }) else { check(false,"find button "+name); return }
    b.performClick(nil)
}
var shots = [String:NSBitmapImageRep]()
func shoot(_ name:String) {
    let v = app.view
    for a in v.subviews {
        check(v.bounds.contains(a.frame),"\(name): \(type(of:a)) at \(a.frame) stays inside the panel")
        for b in v.subviews where a !== b && a is NSControl && b is NSButton && !(a is NSButton) {
            check(!a.frame.intersects(b.frame),"\(name): text clears the button at \(b.frame)")
        }
    }
    guard let previews else { return }
    let rep = NSBitmapImageRep(bitmapDataPlanes:nil,pixelsWide:Int(v.bounds.width)*2,pixelsHigh:Int(v.bounds.height)*2,bitsPerSample:8,samplesPerPixel:4,hasAlpha:true,isPlanar:false,colorSpaceName:.deviceRGB,bytesPerRow:0,bitsPerPixel:0)!
    rep.size = v.bounds.size
    shots[name] = rep
    NSGraphicsContext.saveGraphicsState()
    NSGraphicsContext.current = NSGraphicsContext(bitmapImageRep:rep)
    let edge = NSBezierPath(roundedRect:v.bounds.insetBy(dx:0.25,dy:0.25),xRadius:15,yRadius:15)
    paper.setFill(); edge.fill()
    ink.withAlphaComponent(0.25).setStroke(); edge.lineWidth = 0.5; edge.stroke()
    NSGraphicsContext.restoreGraphicsState()
    v.cacheDisplay(in:v.bounds,to:rep)
    try! rep.representation(using:.png,properties:[:])!.write(to:URL(fileURLWithPath:previews).appendingPathComponent(name+".png"))
}

// Work interval
check(app.phase == .running && near(left,1200),"starts a 20-minute interval at launch")
app.start(612,resuming:true); app.show(true); shoot("Timer"); app.start(1200)
app.pause()
check(app.phase == .paused && app.item.button!.appearsDisabled,"pause dims the menu bar icon")
app.pause()
check(app.phase == .running && near(left,1200) && !app.item.button!.appearsDisabled,"resume continues")

app.minutes = 180; app.start(10800); app.show(true); app.view.layoutSubtreeIfNeeded()
check(app.counter!.attributedStringValue.size().width < 142 && app.counter!.stringValue.count == 6,"the longest interval clears the horizon")
app.minutes = 20; app.start(1200)

// Menu bar time
app.flipTime()
check(app.item.button!.title == "20m","menu bar shows the minutes left")
app.start(60.5)
check(app.item.button!.title == "2m","minutes round up")
spin(1)
check(app.item.button!.title == "1m","menu bar minutes count down on their own")
app.flipTime()
check(app.item.button!.title.isEmpty,"menu bar time switches off")

// Settings save without a Save button
app.settings(); shoot("Settings")
app.field.stringValue = "31"
press("Light theme")
check(app.field.stringValue == "31" && light,"changing the theme keeps the typed interval")
shoot("SettingsLight")
app.close()
check(app.minutes == 31 && UserDefaults.standard.integer(forKey:"minutes") == 31 && near(left,1860),"closing Settings saves the interval")
app.show(true); shoot("Light"); app.close()
for bad in ["0","181","abc",""] {
    app.settings(); app.field.stringValue = bad; app.close()
    check(app.minutes == 31,"interval \"\(bad)\" is rejected")
}
app.settings(); press("Dark theme")
let before = app.deadline
press("Auto-start timer"); press("Auto-start breaks")
check(!app.autoTimer && !app.autoBreak && app.deadline == before,"switches save at once and leave the timer alone")
press("Auto-start timer")

// A reminder waits for Settings, then for you
app.start(0.2); spin(0.5)
check(app.phase == .due && app.editing,"a due reminder waits while Settings is open")
press("Close settings")
check(app.phase == .due && app.panel.isVisible,"the reminder appears after Settings closes")
shoot("Reminder")
press("Snooze 5 min")
check(app.phase == .running && near(left,300) && !app.panel.isVisible,"snooze waits five minutes")

app.start(0.2); spin(0.5); app.show(true); app.close()
check(app.phase == .due,"the right-click menu can still act on a pending reminder")
app.show(true); app.toggle()
check(app.phase == .running && near(left,300),"dismissing a reminder snoozes it")

// Display sleep
app.start(600); app.sleeping(); app.woke()
check(near(left,600),"a short display blank keeps the interval")
app.sleeping(); app.sleptAt = Date(timeIntervalSinceNow:-60); app.woke()
check(near(left,1860),"a longer absence counts as a break")
app.sleeping(); app.start(0.2); spin(0.5)
check(app.phase == .due && !app.panel.isVisible,"no reminder while the display is off")
app.woke()
check(app.phase == .due && app.panel.isVisible,"the reminder appears on wake")
app.start(600); app.pause(); app.sleeping(); app.sleptAt = Date(timeIntervalSinceNow:-60); app.woke()
check(app.phase == .paused && near(app.remaining,600),"a paused timer stays paused through sleep")
app.pause()

// Full break
app.flipBreak()
app.start(0.2); spin(0.5)
check(app.phase == .resting && app.panel.isVisible,"a break starts on its own")
shoot("Break")
press("End break early")
check(app.phase == .running && near(left,1860),"ending early starts the next interval")
app.takeBreak()
var restLeft: Double { app.breakEnd-ProcessInfo.processInfo.systemUptime }
check(abs(restLeft-20) < 0.5,"a break is scheduled for 20 seconds")
app.breakEnd -= 16 // Skip ahead, then let the real countdown finish.
spin(1.5)
check(app.scene!.height > 0.75,"the iris rises during a break")
app.close(); spin(1)
check(app.phase == .resting && (1...3).contains(app.lastSecond),"closing the panel keeps the countdown going")
spin(2.5)
check(app.phase == .running && near(left,1860) && !app.panel.isVisible,"the break ends on time and the next interval starts")
app.flipTimer(); app.takeBreak(); app.endBreak()
check(app.phase == .paused && near(app.remaining,1860),"with auto-start off the next interval waits")

let today = Calendar.current.startOfDay(for:Date())
check(app.insights.days[today]?.breaks == 1,"only completed breaks count")
check((app.insights.days[today]?.snoozes ?? 0) >= 2,"snoozes recorded")
app.autoTimer = true
app.insights.idle = true
app.start(300)
let now = Date()
check(!app.checkIdle(119,now:now),"brief inactivity ignored")
check(app.checkIdle(130,now:now+130),"long idle defers reminder")
check(app.checkIdle(0,now:now+140) && near(left,1860),"return restarts interval")
check((app.insights.days[today]?.away ?? 0) >= 140,"time away recorded")
app.start(300)
app.insights.lastCheck = now-200
check(app.checkIdle(135,now:now),"second idle interval detected")
app.insights.idle = false
check(app.phase == .running && near(left,1860),"disabling idle detection restores alarm")
app.insights.keys.action(0)
check(app.phase == .resting,"start shortcut")
app.insights.keys.action(1)
check(app.phase == .running && near(left,300),"snooze shortcut")
app.insights.keys.action(0)
app.insights.keys.action(2)
check(app.phase == .running && near(left,1860),"dismiss shortcut")
if let previews {
    MainActor.assumeIsolated {
        for i in 0..<80 {
            let date = Calendar.current.date(byAdding:.day,value:-i,to:today)!
            app.insights.days[date] = DayLog(breaks:(i*13+i/4+3)%8,snoozes:i%3,away:600+i)
        }
        let renderer = ImageRenderer(content:InsightView(stats:app.insights).background(Color(nsColor:.windowBackgroundColor)).environment(\.colorScheme,.dark))
        renderer.scale = 2
        if let image = renderer.cgImage {
            let bytes=NSBitmapImageRep(cgImage:image).representation(using:.png,properties:[:])!
            try! bytes.write(to:URL(fileURLWithPath:previews).appendingPathComponent("Insights.png"))
        }
    }
}
// The README banner: three real panels on the brand color.
if let previews {
    let size = NSSize(width:920,height:260)
    let rep = NSBitmapImageRep(bitmapDataPlanes:nil,pixelsWide:1840,pixelsHigh:520,bitsPerSample:8,samplesPerPixel:4,hasAlpha:true,isPlanar:false,colorSpaceName:.deviceRGB,bytesPerRow:0,bitsPerPixel:0)!
    rep.size = size
    NSGraphicsContext.saveGraphicsState()
    NSGraphicsContext.current = NSGraphicsContext(bitmapImageRep:rep)
    let c = NSGraphicsContext.current!.cgContext
    NSBezierPath(roundedRect:NSRect(origin:.zero,size:size),xRadius:22,yRadius:22).addClip()
    c.setFillColor(rgb(0xA8D8E2))
    c.fill(CGRect(origin:.zero,size:size))
    for (x,name) in zip([38,332,626],["Timer","Reminder","Break"]) { shots[name]!.draw(in:NSRect(x:x,y:40,width:256,height:180),from:.zero,operation:.sourceOver,fraction:1,respectFlipped:false,hints:nil) }
    NSGraphicsContext.restoreGraphicsState()
    try! rep.representation(using:.png,properties:[:])!.write(to:URL(fileURLWithPath:previews).appendingPathComponent("Banner.png"))
}

UserDefaults.standard.removePersistentDomain(forName:domain)
print("All checks passed")
