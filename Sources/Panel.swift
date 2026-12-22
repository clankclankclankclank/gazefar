import Cocoa
import ServiceManagement

final class Panel: NSPanel {
    #if HEADLESS
    var shown = false
    override var isVisible:Bool {shown}
    override func orderOut(_ sender:Any?) {shown=false}
    #endif
    override var canBecomeKey: Bool { true }
    override func cancelOperation(_ sender: Any?) { (delegate as? App)?.dismiss() }
}

extension App {
    func setUpPanel() {
        panel.isOpaque = false
        panel.backgroundColor = .clear
        panel.hasShadow = true
        panel.level = .popUpMenu
        panel.collectionBehavior = [.canJoinAllSpaces,.fullScreenAuxiliary,.transient]
        panel.hidesOnDeactivate = false
        panel.autorecalculatesKeyViewLoop = true
        panel.delegate = self
        panel.contentView = view
        view.wantsLayer = true
        view.layer?.cornerRadius = 15
        view.layer?.borderWidth = 0.5
        themeWatch = NSApp.observe(\.effectiveAppearance) { [weak self] _,_ in
            DispatchQueue.main.async { if let self, self.panel.isVisible { self.render() } }
        }
    }

    // MARK: Showing and hiding

    @objc func toggle() { if panel.isVisible { dismiss() } else { show(true) } }
    /// Closing a reminder by hand snoozes it. Otherwise nothing would ever remind again.
    func dismiss() { if phase == .due && !editing { snooze() } else { close() } }
    @objc func close() {
        if editing { commitInterval() }
        let pending = editing && phase == .due
        editing = false
        panel.orderOut(nil)
        refresh?.invalidate()
        if pending { DispatchQueue.main.async { [weak self] in self?.presentDue() } }
    }
    func windowDidResignKey(_ notification:Notification) {
        // Pressing the menu bar icon toggles the panel itself. Closing here first would make it reopen.
        let onIcon = NSEvent.pressedMouseButtons != 0 && item.button?.window?.frame.contains(NSEvent.mouseLocation) == true
        if panel.isVisible && !onIcon { dismiss() }
    }
    func show(_ interactive:Bool) {
        #if HEADLESS
        render(); panel.shown = true
        #else
        guard let w = item.button?.window, let screen = w.screen ?? NSScreen.main else { return }
        let r = screen.visibleFrame
        panel.setFrameTopLeftPoint(NSPoint(x:max(r.minX+8,min(w.frame.midX-128,r.maxX-264)),y:min(r.maxY,screen.frame.maxY-NSStatusBar.system.thickness)-7))
        render()
        if interactive { panel.makeKeyAndOrderFront(nil) } else { panel.orderFrontRegardless() }
        #endif
    }

    // MARK: Building blocks

    @discardableResult func label(_ title:String,_ x:CGFloat,_ y:CGFloat,_ size:CGFloat,_ color:NSColor = ink,_ weight:NSFont.Weight = .regular) -> NSTextField {
        let l = NSTextField(labelWithString:title)
        l.font = .systemFont(ofSize:size,weight:weight)
        l.textColor = color
        l.sizeToFit()
        l.setFrameOrigin(NSPoint(x:x,y:y))
        view.addSubview(l)
        return l
    }
    /// The primary button is filled and answers Return.
    @discardableResult func button(_ title:String,_ action:Selector,_ frame:NSRect = NSMakeRect(14,13,228,32), primary:Bool = false) -> Button {
        let b = Button(frame:frame)
        b.isBordered = false
        b.title = title
        b.primary = primary
        if primary { b.keyEquivalent = "\r" }
        b.target = self
        b.action = action
        view.addSubview(b)
        return b
    }
    func symbol(_ image:NSImage?,_ text:String,_ action:Selector,_ x:CGFloat,_ y:CGFloat) {
        let b = NSButton(image:image ?? NSImage(),target:self,action:action)
        b.imageScaling = .scaleNone
        b.symbolConfiguration = NSImage.SymbolConfiguration(pointSize:13,weight:.regular)
        b.frame = NSMakeRect(x,y,30,30)
        b.isBordered = false
        b.contentTintColor = ink
        b.toolTip = text
        b.setAccessibilityLabel(text)
        view.addSubview(b)
    }
    func eye(_ x:CGFloat,_ y:CGFloat) {
        let v = NSImageView(frame:NSMakeRect(x,y,20,20))
        v.image = mark(20)
        v.contentTintColor = ink
        view.addSubview(v)
    }
    @discardableResult func horizon(_ height:CGFloat) -> Horizon {
        let v = Horizon(frame:NSMakeRect(166,64,72,52))
        v.height = height
        scene = v
        view.addSubview(v)
        return v
    }
    func rule(_ y:CGFloat) {
        let line = NSView(frame:NSMakeRect(15,y,226,0.5))
        line.wantsLayer = true
        line.layer?.backgroundColor = ink.withAlphaComponent(0.21).cgColor
        view.addSubview(line)
    }
    @discardableResult func setting(_ title:String,_ detail:String,_ on:Bool,_ action:Selector,_ y:CGFloat) -> NSTextField {
        label(title,14,y,13,ink,.medium)
        let info = label(detail,14,y-16,11,muted)
        let control = Toggle(frame:NSMakeRect(207,y-13,36,26))
        control.setButtonType(.toggle)
        control.isBordered = false
        control.state = on ? .on : .off
        control.target = self
        control.action = action
        control.setAccessibilityLabel(title)
        control.setAccessibilityHelp(detail)
        view.addSubview(control)
        return info
    }

    // MARK: Drawing

    func render() {
        let draft = field.stringValue
        refresh?.invalidate()
        view.subviews.forEach { $0.removeFromSuperview() }
        panel.appearance = NSAppearance(named:light ? .aqua : .darkAqua)
        view.layer?.backgroundColor = paper.cgColor
        view.layer?.borderColor = ink.withAlphaComponent(0.25).cgColor
        let top = panel.frame.maxY
        panel.setContentSize(NSMakeSize(256,editing ? 344 : 180))
        panel.setFrameTopLeftPoint(NSPoint(x:panel.frame.minX,y:top))
        if editing { renderSettings(draft); return }

        eye(15,147)
        let name = label("GazeFar",40,148,14,ink,.semibold)
        name.font = wide(14,.semibold)
        name.sizeToFit()
        if repository != nil { symbol(githubImage(),"GitHub repository",#selector(github),153,142) }
        symbol(NSImage(systemSymbolName:"gearshape",accessibilityDescription:nil),"Settings",#selector(settings),184,142)
        symbol(NSImage(systemSymbolName:"power",accessibilityDescription:nil),"Quit GazeFar",#selector(quit),215,142)
        rule(136)
        if phase == .due {
            horizon(0)
            label("Time to look far",14,104,16,ink,.semibold)
            label("At least 20 feet (6 m),",14,82,12,muted)
            label(soundOn ? "until you hear the chime." : "for \(App.rest) seconds.",14,66,12,muted)
            button("Snooze 5 min",#selector(snooze),NSMakeRect(14,13,110,32))
            button("Start break",#selector(takeBreak),NSMakeRect(132,13,110,32),primary:true)
            return
        }
        let running = phase == .running
        let face = horizon(1)
        face.alphaValue = phase == .paused ? 0.45 : 1
        let caption = phase == .resting ? "Look 20 feet (6 m) away" : (running ? "Next break at " + deadline.formatted(date:.omitted,time:.shortened) : "Paused")
        label(caption,14,107,12,muted,.medium)
        let time = label("",12,61,30,ink,.medium)
        time.font = wide(30,.medium)
        time.frame.size = NSMakeSize(144,40)
        counter = time
        if phase == .resting {
            time.stringValue = clock(lastSecond)
            face.height = 1-CGFloat(lastSecond)/CGFloat(App.rest)
            button("End break early",#selector(endBreak))
            return
        }
        let action = running ? "Pause" : (remaining >= span ? "Start" : "Resume")
        let control = button("",#selector(pause),NSMakeRect(14,13,44,32))
        control.glyph = NSImage(systemSymbolName:running ? "pause.fill" : "play.fill",accessibilityDescription:nil)
        control.toolTip = action
        control.setAccessibilityLabel(action)
        let update = { [weak self, weak face, weak time] in
            guard let self else { return }
            let s = max(0,Int(ceil(running ? self.deadline.timeIntervalSinceNow : self.remaining)))
            face?.height = Double(s)/max(1,self.span)
            time?.stringValue = clock(s)
        }
        update()
        if running {
            let timer = Timer(timeInterval:1,repeats:true) { _ in update() }
            refresh = timer
            RunLoop.main.add(timer,forMode:.common)
        }
        button("Take a break",#selector(takeBreak),NSMakeRect(66,13,176,32))
    }

    // MARK: Settings (every change applies at once)

    @objc func settings() {
        if !editing { field.stringValue = String(minutes) }
        editing = true
        show(true)
    }
    @objc func back() {
        commitInterval()
        editing = false
        if phase == .due { presentDue() } else { render() }
    }
    func renderSettings(_ draft:String) {
        label("Settings",14,312,15,ink,.semibold)
        if let version = Bundle.main.object(forInfoDictionaryKey:"CFBundleShortVersionString") as? String {
            label("Version "+version,82,314,11,muted)
        }
        symbol(NSImage(systemSymbolName:"xmark",accessibilityDescription:nil),"Close settings",#selector(back),215,307)
        rule(299)
        label("Theme",14,271,13,ink,.medium)
        for (index,name) in Theme.allCases.enumerated() {
            let b = button(name.title,#selector(pickTheme(_:)),NSMakeRect(101+CGFloat(index)*48,266,45,27))
            b.primary = name == theme
            b.tag = index
            b.setAccessibilityLabel(name.title+" theme")
            b.setAccessibilityValue(name == theme ? "Selected" : "Unselected")
        }
        label("Break interval",14,233,13,ink,.medium)
        field = NSTextField(string:draft)
        field.frame = NSMakeRect(158,228,52,26)
        field.font = .monospacedDigitSystemFont(ofSize:14,weight:.medium)
        field.alignment = .center
        field.bezelStyle = .roundedBezel
        field.target = self
        field.action = #selector(enterInterval)
        (field.cell as? NSTextFieldCell)?.sendsActionOnEndEditing = false
        field.setAccessibilityLabel("Minutes between breaks, 1 to 180")
        field.toolTip = "1–180 minutes"
        view.addSubview(field)
        label("min",215,233,12,muted)
        rule(218)
        setting("Auto-start timer","On launch and after breaks",autoTimer,#selector(flipTimer),193)
        setting("Auto-start breaks","Start without asking",autoBreak,#selector(flipBreak),152)
        setting("Sounds","Countdown cues and chime",soundOn,#selector(flipSound),111)
        setting("Time in menu bar","Minutes until the next break",showTime,#selector(flipTime),70)
        loginDetail = setting("Open at login","Start with your Mac",SMAppService.mainApp.status == .enabled,#selector(flipLogin(_:)),29)
    }
    @objc func pickTheme(_ sender:Button) {
        theme = Theme.allCases[sender.tag]
        render()
    }
    @objc func flipTimer() { autoTimer.toggle() }
    @objc func flipBreak() { autoBreak.toggle() }
    @objc func flipSound() { soundOn.toggle(); play("one") }
    @objc func flipTime() { showTime.toggle(); icon() }
    @objc func flipLogin(_ sender:Toggle) {
        let service = SMAppService.mainApp
        do { if sender.state == .on { try service.register() } else { try service.unregister() } }
        catch { NSLog("GazeFar login item: %@",error.localizedDescription) }
        let wanted = sender.state == .on
        sender.state = service.status == .enabled ? .on : .off
        if (sender.state == .on) != wanted {
            NSSound.beep()
            loginDetail?.stringValue = "Allow it in System Settings"
            loginDetail?.sizeToFit()
            SMAppService.openSystemSettingsLoginItems()
        }
    }
    var typedInterval: Int? {
        Int(field.stringValue.trimmingCharacters(in:.whitespaces)).flatMap { App.limits.contains($0) ? $0 : nil }
    }
    /// Return keeps the field open. An invalid number turns red so it can be fixed.
    @objc func enterInterval() {
        field.textColor = typedInterval == nil ? .systemRed : .controlTextColor
        if typedInterval == nil { NSSound.beep() } else { commitInterval() }
        field.selectText(nil)
    }
    /// Leaving Settings saves a valid number and drops an invalid one.
    func commitInterval() {
        if let value = typedInterval { changeInterval(value) }
        field.stringValue = String(minutes)
    }

    // MARK: GitHub (shown once Info.plist has a RepositoryURL)

    var repository: URL? {
        #if HEADLESS
        return URL(string:"https://github.com/clankclankclankclank/gazefar")
        #else
        guard let raw = Bundle.main.object(forInfoDictionaryKey:"RepositoryURL") as? String,
              let url = URL(string:raw), url.scheme == "https", url.host == "github.com",
              url.pathComponents.count >= 3 else { return nil }
        return url
        #endif
    }
    @objc func github() { if let url = repository { NSWorkspace.shared.open(url) } }
}
