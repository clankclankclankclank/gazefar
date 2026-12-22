import Cocoa

extension App {
    @objc func statusClick() {
        let event = NSApp.currentEvent
        if event?.type == .rightMouseUp || event?.modifierFlags.contains(.control) == true {
            showQuickMenu()
        } else {
            toggle()
        }
    }

    func showQuickMenu() {
        guard let button = item.button, let window = button.window else { return }
        close()
        let menu = quickMenu()
        activeMenu = menu
        button.highlight(true)
        defer {
            button.highlight(false)
            activeMenu = nil
        }
        let anchor = NSPoint(x:window.frame.minX, y:window.frame.minY - 4)
        menu.popUp(positioning:nil, at:anchor, in:nil)
    }

    @objc func openTimer() { show(true) }

    func quickMenu() -> NSMenu {
        let menu = NSMenu(title:"GazeFar")
        menu.minimumWidth = 234
        func row(_ title:String, _ symbol:String, _ action:Selector, key:String = "") {
            let entry = menu.addItem(withTitle:title, action:action, keyEquivalent:key)
            entry.target = self
            entry.image = NSImage(systemSymbolName:symbol, accessibilityDescription:nil)
        }
        row("Open GazeFar", "eye", #selector(openTimer))
        menu.items[0].image = mark(18)
        menu.addItem(.separator())
        switch phase {
        case .running, .paused:
            if phase == .running {
                row("Pause Timer", "pause", #selector(pause))
            } else {
                row(remaining >= span ? "Start Timer" : "Resume Timer", "play", #selector(pause))
            }
            row("Restart Timer", "arrow.clockwise", #selector(restart))
            row("Take a Break Now", "cup.and.saucer", #selector(takeBreak))
        case .due:
            row("Start 20-Second Break", "eye", #selector(takeBreak))
            row("Remind Me in 5 Minutes", "clock", #selector(snooze))
            row("Skip Break", "forward.end", #selector(endBreak))
        case .resting:
            row("End Break Early", "forward.end", #selector(endBreak))
            row("Remind Me in 5 Minutes", "clock", #selector(snooze))
        }
        menu.addItem(.separator())
        let interval = menu.addItem(withTitle:"Break Interval", action:nil, keyEquivalent:"")
        interval.image = NSImage(systemSymbolName:"timer", accessibilityDescription:nil)
        let choices = NSMenu(title:"Break Interval")
        for value in Set([10,15,20,25,30,45,60,minutes]).sorted() {
            let choice = choices.addItem(withTitle:"\(value) min", action:#selector(selectInterval(_:)), keyEquivalent:"")
            choice.tag = value
            choice.target = self
            choice.state = value == minutes ? .on : .off
        }
        choices.addItem(.separator())
        choices.addItem(withTitle:"Custom…", action:#selector(settings), keyEquivalent:"").target = self
        interval.submenu = choices
        row("Insights & Shortcuts…", "chart.bar", #selector(openInsights))
        row("Settings…", "gearshape", #selector(settings), key:",")
        menu.addItem(.separator())
        row("Quit GazeFar", "power", #selector(quit), key:"q")
        return menu
    }

    @objc func selectInterval(_ sender:NSMenuItem) {
        changeInterval(sender.tag)
    }
}
