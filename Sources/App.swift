import Cocoa
import Combine

/// Timer state, sounds and display sleep. Panel.swift and QuickMenu.swift draw it.
final class App: NSObject, NSApplicationDelegate, NSWindowDelegate {
    let insights = Insights()
    var subscriptions = Set<AnyCancellable>()
    enum Phase { case running, paused, due, resting }
    static let rest = 20
    static let limits = 1...180

    #if HEADLESS
    let item = MockItem()
    #else
    let item = NSStatusBar.system.statusItem(withLength:NSStatusItem.variableLength)
    #endif
    let panel = Panel(contentRect:NSMakeRect(0,0,256,180), styleMask:[.borderless,.nonactivatingPanel], backing:.buffered, defer:false)
    let view = NSView(frame:NSMakeRect(0,0,256,180))

    // Preferences
    var minutes = min(limits.upperBound,max(limits.lowerBound,UserDefaults.standard.object(forKey:"minutes") as? Int ?? 20))
    var autoTimer = App.flag("autoTimer",true) { didSet { UserDefaults.standard.set(autoTimer,forKey:"autoTimer") } }
    var autoBreak = App.flag("autoBreak",true) { didSet { UserDefaults.standard.set(autoBreak,forKey:"autoBreak") } }
    var soundOn = App.flag("sound",true) { didSet { UserDefaults.standard.set(soundOn,forKey:"sound") } }
    var showTime = App.flag("menuBarTime",false) { didSet { UserDefaults.standard.set(showTime,forKey:"menuBarTime") } }
    static func flag(_ key:String,_ fallback:Bool) -> Bool { UserDefaults.standard.object(forKey:key) as? Bool ?? fallback }

    // Timer
    var phase = Phase.running
    var span: TimeInterval = 1200
    var deadline = Date()
    var remaining: TimeInterval = 0
    var breakEnd: TimeInterval = 0
    var lastSecond = App.rest
    var sleptAt: Date?
    var alarm: Timer?
    var minuteTimer: Timer?

    // Panel
    var editing = false
    var field = NSTextField()
    var refresh: Timer?
    var themeWatch: NSKeyValueObservation?
    weak var scene: Horizon?
    weak var counter: NSTextField?
    weak var loginDetail: NSTextField?
    weak var activeMenu: NSMenu?

    let sounds = ["Minimal","Nature","Mechanical"].flatMap { pack in ["remind","start","tick","three","two","one","finish"].map { pack + $0 } }.reduce(into:[String:NSSound]()) { result,name in
        if let url = Bundle.main.url(forResource:name,withExtension:"wav") {
            result[name] = NSSound(contentsOf:url,byReference:false)
        }
    }
    func play(_ name:String) {
        guard soundOn, sleptAt == nil, let cue = sounds[insights.pack + name] else { return }
        cue.volume = name == "tick" ? 0.22 : 0.52
        cue.play()
    }

    func applicationDidFinishLaunching(_ notification:Notification) {
        #if !HEADLESS
        guard NSRunningApplication.runningApplications(withBundleIdentifier:"local.glintide.timer").count <= 1 else { NSApp.terminate(nil); return }
        #endif
        setupInsights()
        setUpPanel()
        item.button?.target = self
        item.button?.action = #selector(statusClick)
        item.button?.sendAction(on:[.leftMouseUp,.rightMouseUp])
        item.button?.imagePosition = .imageLeading
        item.button?.image = mark(20)
        let center = NSWorkspace.shared.notificationCenter
        center.addObserver(self,selector:#selector(woke),name:NSWorkspace.screensDidWakeNotification,object:nil)
        center.addObserver(self,selector:#selector(sleeping),name:NSWorkspace.screensDidSleepNotification,object:nil)
        nextInterval()
    }
    /// Opening the app again shows the panel, which helps when the notch hides the menu bar icon.
    func applicationShouldHandleReopen(_ sender:NSApplication, hasVisibleWindows:Bool) -> Bool {
        show(true)
        return false
    }

    // MARK: Display sleep

    /// The alarm stays armed. presentDue() holds a reminder back until the display is on.
    @objc func sleeping() {
        if let from = insights.awaySince { insights.recordAway(from,Date()); insights.awaySince = nil }
        insights.timer?.fireDate = .distantFuture
        sleptAt = Date()
        if phase != .resting { close() }
    }
    /// Time away of at least one break already rested the eyes. A shorter blank changes nothing.
    @objc func woke() {
        guard let since = sleptAt else { return }
        insights.timer?.fireDate = Date(timeIntervalSinceNow:15)
        sleptAt = nil
        insights.lastCheck = Date()
        guard phase != .paused else { return }
        if Date().timeIntervalSince(since) >= Double(App.rest) { insights.recordAway(since,Date()); nextInterval() }
        else if phase == .due { presentDue() }
    }

    // MARK: Work interval

    func nextInterval() {
        if autoTimer { start(Double(minutes*60)) }
        else {
            alarm?.invalidate()
            remaining = Double(minutes*60); span = remaining
            phase = .paused
            icon()
        }
        if !editing { close() }
    }
    func start(_ seconds:TimeInterval, resuming:Bool = false) {
        if !resuming { span = seconds }
        alarm?.invalidate()
        insights.awaySince = nil
        insights.lastCheck = Date()
        phase = .running
        deadline = Date().addingTimeInterval(seconds)
        let timer = Timer(fire:deadline,interval:0,repeats:false) { [weak self] _ in self?.due() }
        timer.tolerance = min(3,seconds/100)
        alarm = timer
        RunLoop.main.add(timer,forMode:.common)
        icon()
    }
    @objc func pause() {
        if phase == .running {
            remaining = max(0.1,deadline.timeIntervalSinceNow)
            alarm?.invalidate()
            phase = .paused
            icon()
        } else if phase == .paused { start(remaining,resuming:true) }
        if panel.isVisible { render() }
    }
    @objc func restart() { start(Double(minutes*60)); close() }
    @objc func snooze() { insights.log(\.snoozes); start(300); close() }
    func changeInterval(_ value:Int) {
        guard App.limits.contains(value), value != minutes else { return }
        minutes = value
        UserDefaults.standard.set(value,forKey:"minutes")
        switch phase {
        case .paused:
            remaining = Double(minutes*60)
            span = remaining
            icon()
        case .running:
            start(Double(minutes*60))
        case .resting, .due:
            break // Apply the new interval after the current break.
        }
    }

    // MARK: Break

    func due() {
        if checkIdle() {
            if insights.awaySince != nil {
                phase = .due
                icon()
            }
            return
        }
        activeMenu?.cancelTracking()
        phase = .due
        icon()
        presentDue()
    }
    func presentDue() {
        guard phase == .due, !editing, sleptAt == nil, insights.awaySince == nil else { return }
        if autoBreak { takeBreak() } else { play("remind"); show(false) }
    }
    @objc func takeBreak() {
        alarm?.invalidate()
        editing = false
        insights.awaySince = nil
        phase = .resting
        icon()
        lastSecond = App.rest
        breakEnd = ProcessInfo.processInfo.systemUptime + Double(App.rest)
        show(false)
        play("start")
        let timer = Timer(fire:Date(timeIntervalSinceNow:1),interval:1,repeats:true) { [weak self] _ in self?.tick() }
        alarm = timer
        RunLoop.main.add(timer,forMode:.common)
    }
    func tick() {
        let seconds = max(0,Int((breakEnd-ProcessInfo.processInfo.systemUptime).rounded()))
        guard seconds < lastSecond else { return }
        lastSecond = seconds
        if seconds == 0 {
            activeMenu?.cancelTracking()
            insights.log(\.breaks)
            play("finish")
            nextInterval()
            return
        }
        scene?.height = 1-CGFloat(seconds)/CGFloat(App.rest)
        counter?.stringValue = clock(seconds)
        play([3:"three",2:"two",1:"one"][seconds] ?? "tick")
    }
    @objc func endBreak() { nextInterval() }
    @objc func quit() { NSApp.terminate(nil) }

    // MARK: Menu bar icon

    func icon() {
        minuteTimer?.invalidate()
        let status: String
        switch phase {
        case .running: status = "Next break at " + deadline.formatted(date:.omitted,time:.shortened)
        case .paused: status = "Paused"
        case .due: status = "Break time"
        case .resting: status = "Rest your eyes"
        }
        item.button?.toolTip = "GazeFar · " + status
        item.button?.setAccessibilityLabel("GazeFar, " + status)
        item.button?.appearsDisabled = phase == .paused
        guard showTime, phase == .running || phase == .paused else { item.button?.title = ""; return }
        let left = Int(ceil((phase == .running ? deadline.timeIntervalSinceNow : remaining)/60))
        item.button?.title = "\(max(1,left))m"
        // Wake once per minute, exactly when the number changes.
        if phase == .running, left > 1 {
            let timer = Timer(fire:deadline.addingTimeInterval(-Double(left-1)*60),interval:0,repeats:false) { [weak self] _ in self?.icon() }
            minuteTimer = timer
            RunLoop.main.add(timer,forMode:.common)
        }
    }
}

func clock(_ seconds:Int) -> String { String(format:"%d:%02d",seconds/60,seconds%60) }
