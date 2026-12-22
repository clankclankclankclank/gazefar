<p align="center"><img src="Brand/Icon.png" width="132" alt="GazeFar icon: an eyelid, an iris and a horizon line"></p>
<h1 align="center">GazeFar for Mac</h1>
<p align="center"><b>Your eyes have been locked on your Mac for a while. GazeFar gets them to look up.</b></p>
<p align="center">A free eye break reminder for the Mac menu bar. It follows the 20-20-20 rule: every 20 minutes, look 20 feet away for 20 seconds.</p>
<p align="center">
  <img src="Assets/macos.svg" alt="macOS 14 or later">
  <img src="Assets/chip.svg" alt="Apple silicon">
  <img src="Assets/swift.svg" alt="Swift, no dependencies">
  <a href="LICENSE"><img src="Assets/license.svg" alt="MIT license"></a>
</p>

<p align="center"><img src="Assets/demo.gif" width="720" alt="Time-lapse: the iris sinks to the horizon as the timer runs down, then rises again during a 20-second break"></p>

## Install on your Mac

Paste this into Terminal:

```sh
curl -fsSL https://projects.deeronmohapatra.com/gazefar.sh | sh
```

<p align="center"><img src="Assets/install.svg" width="680" alt="Terminal output of the installer"></p>

That's it. Look for the eye in your menu bar. Run the same line again to update.

Works on any MacBook, iMac, Mac mini or Mac Studio with Apple silicon (M1 or newer) and macOS 14 Sonoma or later. The [installer](install.sh) is short, so read it first if you like: it downloads the latest release, checks it, copies it to Applications and opens it.

## Made for the Mac

- **It's a real Mac app.** Written in Swift and AppKit, with no Electron and no third-party code. About 1,000 lines and a 1.5 MB download.
- **It lives in the menu bar.** No Dock icon, no account, no window to manage. It can match your Mac's light or dark theme and open at login.
- **You never watch the clock.** The break is timed by sound. Look out of the window, listen to the countdown, and look back when it chimes.
- **The icon is the timer.** The iris sinks toward the horizon as your break gets closer and rises again while you rest.
- **It stays out of your way.** Reminders never take over your keyboard while you type.
- **It notices when you leave.** If your Mac's display sleeps for 20 seconds or more, that counts as a break and the timer starts fresh.
- **It's private.** No analytics and no network requests. Your settings stay on your Mac.

<p align="center"><img src="Previews/Banner.png" width="920" alt="The timer, reminder and break panels"></p>

## Using it

**Click the eye** to see the timer, pause it or take a break now. **Right-click** for a quick menu with snooze, skip and interval presets.

### Insights and shortcuts

Added in 1.4. Right-click the eye and choose **Insights & Shortcuts**. Pick completed breaks, snoozes or minutes away to explore a 13-week heatmap. Counts stay on this Mac. Away time includes display sleep during an active interval. Optional idle detection also counts two minutes or more without input and starts a fresh interval when you return. Reading and videos can register as idle.

Select Minimal, Nature, Mechanical or Silent. The Sounds switch in Settings mutes every pack. Assign Option plus a number, with or without Shift, to start, snooze or dismiss a break. For example, set Start break to **⌥5**. Shortcuts start disabled. Snooze and dismiss apply only during a reminder or break.

<p align="center"><img src="Previews/Insights.png" width="460" alt="Activity heatmap and shortcut preferences with sample counts"></p>

### Settings

Every change applies at once.

| Setting | Default | What it does |
| --- | --- | --- |
| Theme | Dark | Dark, light, or match macOS |
| Break interval | 20 min | Anything from 1 to 180 minutes |
| Auto-start timer | On | Starts counting at launch and after each break |
| Auto-start breaks | On | Turn it off to be asked first, with a 5-minute snooze |
| Sounds | On | Countdown and chime |
| Time in menu bar | Off | Shows the minutes left beside the eye |
| Open at login | Off | Starts with your Mac |

<p align="center">
  <img src="Previews/Settings.png" width="256" alt="Settings in the dark theme">
  &nbsp;&nbsp;
  <img src="Previews/SettingsLight.png" width="256" alt="Settings in the light theme">
</p>

## Questions

<details>
<summary><b>Does the 20-20-20 rule work?</b></summary>
<br>

The [American Optometric Association](https://www.aoa.org/AOA/Images/Patients/Eye%20Conditions/20-20-20-rule.pdf) recommends it for digital eye strain. It's a comfort habit, not a treatment. If your eyes keep hurting, see an eye doctor.
</details>

<details>
<summary><b>I downloaded the zip and macOS won't open it</b></summary>
<br>

GazeFar isn't notarized by Apple, so macOS blocks copies downloaded in a browser. Open it once, click **Done**, then go to **System Settings → Privacy & Security** and click **Open Anyway**. Installing from Terminal skips this step.
</details>

<details>
<summary><b>I can't see the eye in my menu bar</b></summary>
<br>

The notch hides icons when the menu bar is full. Open GazeFar again from Applications and the panel appears.
</details>

<details>
<summary><b>How do I uninstall it?</b></summary>
<br>

Turn off **Open at login** in Settings, quit GazeFar, then run:

```sh
rm -rf /Applications/GazeFar.app
defaults delete local.glintide.timer
```
</details>

## Build it yourself

Apple's Command Line Tools are enough. You don't need Xcode.

```sh
git clone https://github.com/clankclankclankclank/gazefar.git
cd gazefar
sh test.sh
sh build.sh
open GazeFar.app
```

The icon and every sound are generated by code during the build. The tests take about 10 seconds. Use `HEADLESS=1 sh test.sh` to substitute a test menu bar button and skip window presentation.

| Path | What's inside |
| --- | --- |
| `Sources/App.swift` | Timer, breaks, sounds and display sleep |
| `Sources/Insights.swift` and `Sources/Keys.swift` | Activity history, idle detection and global shortcuts |
| `Sources/Panel.swift` | The panel and Settings |
| `Sources/QuickMenu.swift` | The right-click menu |
| `Sources/Mark.swift` | The logo, drawn once for the icon, menu bar and timer |
| `Artwork/` | Generates the icon and sounds |
| `Tests/main.swift` | Tests, which also draw the screenshots on this page |

Bug reports and small pull requests are welcome.

## License

[MIT](LICENSE). If GazeFar gets you to look out of the window today, a star helps the next Mac user with tired eyes find it.
