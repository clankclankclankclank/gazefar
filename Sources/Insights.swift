import Carbon
import SwiftUI

struct DayLog: Codable {
  var breaks = 0, snoozes = 0, away = 0
}
final class Insights: ObservableObject {
  let defaults = UserDefaults.standard
  @Published var days = [Date: DayLog]()
  @Published var idle = false { didSet { defaults.set(idle, forKey: "idle") } }
  @Published var pack = "Minimal" { didSet { defaults.set(pack, forKey: "pack") } }
  @Published var choices = [0, 0, 0]
  @Published var metric = 0
  @Published var message = ""
  let keys = HotKeys()
  var window: NSWindow?
  var timer: Timer?
  var lastCheck = Date()
  var awaySince: Date?
  let codes = [29, 18, 19, 20, 21, 23, 22, 26, 28, 25]
  init() {
    days =
      defaults.data(forKey: "days").flatMap {
        try? JSONDecoder().decode([Date: DayLog].self, from: $0)
      } ?? [:]
    pack = defaults.string(forKey: "pack") ?? "Minimal"
    idle = defaults.bool(forKey: "idle")
    for i in 0..<3 { bind(i, defaults.integer(forKey: "key-\(i)")) }
  }
  func bind(_ i: Int, _ choice: Int) {
    guard (0...20).contains(choice) else { return }
    if choice != 0 && choices.contains(choice) {
      message = "Already assigned in GazeFar."
      return
    }
    guard
      keys.bind(
        i, choice == 0 ? nil : codes[(choice - 1) % 10],
        choice > 10 ? optionKey | shiftKey : optionKey)
    else {
      message = "Shortcut unavailable. Pick another."
      return
    }
    message = ""
    choices[i] = choice
    defaults.set(choice, forKey: "key-\(i)")
  }
  func log(_ field: WritableKeyPath<DayLog, Int>, _ count: Int = 1, at date: Date = Date()) {
    let calendar = Calendar.current
    let day = calendar.startOfDay(for: date)
    days[day, default: DayLog()][keyPath: field] += count
    days = days.filter {
      $0.key >= calendar.date(byAdding: .day, value: -97, to: calendar.startOfDay(for: Date()))!
    }
    defaults.set(try? JSONEncoder().encode(days), forKey: "days")
  }
  func recordAway(_ from: Date, _ to: Date) {
    var start = max(from, Calendar.current.date(byAdding: .day, value: -97, to: to)!)
    while start < to {
      let stop = min(Calendar.current.dateInterval(of: .day, for: start)!.end, to)
      log(\.away, Int(stop.timeIntervalSince(start)), at: start)
      start = stop
    }
  }
}
extension App {
  func setupInsights() {
    insights.keys.action = { [weak self] key in
      guard let self else { return }
      if key == 0 {
        if phase != .resting { takeBreak() }
      } else if phase == .resting || phase == .due {
        if key == 1 { snooze() } else { endBreak() }
      }
    }
    insights.$idle.sink { [weak self] enabled in
      guard let self else { return }
      insights.timer?.invalidate()
      if !enabled, insights.awaySince != nil, phase != .paused { nextInterval() }
      insights.awaySince = nil
      insights.lastCheck = Date()
      if enabled {
        let timer = Timer.scheduledTimer(withTimeInterval: 15, repeats: true) { [weak self] _ in
          self?.checkIdle()
        }
        timer.tolerance = 3
        insights.timer = timer
      }
    }.store(in: &subscriptions)
  }
  @discardableResult func checkIdle(
    _ seconds: Double = [
      CGEventType.keyDown, .mouseMoved, .leftMouseDown, .rightMouseDown, .scrollWheel,
      .leftMouseDragged, .flagsChanged,
    ].map { CGEventSource.secondsSinceLastEventType(.combinedSessionState, eventType: $0) }.min()
      ?? 0, now: Date = Date()
  ) -> Bool {
    guard insights.idle, sleptAt == nil, phase != .paused, phase != .resting, seconds.isFinite
    else { return false }
    let input = now.addingTimeInterval(-seconds)
    let start = insights.awaySince ?? max(input, insights.lastCheck)
    if seconds >= 120 && now.timeIntervalSince(start) >= 120 {
      insights.awaySince = start
      if phase == .due && !editing && panel.isVisible { close() }
      return true
    }
    if let from = insights.awaySince {
      insights.recordAway(from, input)
      insights.awaySince = nil
      nextInterval()
      return true
    }
    return false
  }
  @objc func openInsights() {
    if insights.window == nil {
      let w = NSWindow(
        contentViewController: NSHostingController(rootView: InsightView(stats: insights)))
      w.title = "GazeFar"
      w.isReleasedWhenClosed = false
      w.center()
      insights.window = w
    }
    NSApp.activate(ignoringOtherApps: true)
    insights.window?.makeKeyAndOrderFront(nil)
  }
}
struct InsightView: View {
  @ObservedObject var stats: Insights
  let fields: [KeyPath<DayLog, Int>] = [\.breaks, \.snoozes, \.away]
  func segments(_ values: [String], selection: Binding<Int>) -> some View {
    HStack(spacing: 3) {
      ForEach(values.indices, id: \.self) { i in
        let selected = i == selection.wrappedValue
        SwiftUI.Button {
          selection.wrappedValue = i
        } label: {
          Text(values[i]).font(.system(size: 12, weight: .medium)).frame(
            maxWidth: .infinity, minHeight: 28
          )
          .foregroundStyle(selected ? Color.black : Color.primary)
          .background(
            selected ? Color(red: 0.66, green: 0.85, blue: 0.89) : Color.secondary.opacity(0.12),
            in: RoundedRectangle(cornerRadius: 6))
        }.buttonStyle(.plain).accessibilityAddTraits(selected ? .isSelected : [])
      }
    }
  }
  var body: some View {
    let cal = Calendar.current
    let today = cal.startOfDay(for: Date())
    let offset = (cal.component(.weekday, from: today) + 5) % 7
    let dates = (0..<91).map { cal.date(byAdding: .day, value: $0 - 84 - offset, to: today)! }
    let week = dates.filter { $0 <= today }.suffix(7).map { stats.days[$0] ?? DayLog() }
    VStack(alignment: .leading, spacing: 14) {
      Text("Last seven days").font(.title2.bold())
      segments(
        [
          "\(week.reduce(0){$0+$1.breaks}) completed", "\(week.reduce(0){$0+$1.snoozes}) snoozes",
          "\(week.reduce(0){$0+$1.away}/60) min away",
        ], selection: $stats.metric)
      HStack {
        Text(dates[0].formatted(.dateTime.month().day()))
        Spacer()
        Text(today.formatted(.dateTime.month().day()))
      }.font(.caption).foregroundStyle(.secondary)
      LazyHGrid(rows: Array(repeating: GridItem(.fixed(17), spacing: 4), count: 7), spacing: 5) {
        ForEach(dates, id: \.self) { date in
          let value = (stats.days[date] ?? DayLog())[keyPath: fields[stats.metric]]
          let label =
            date.formatted(date: .abbreviated, time: .omitted) + " · " + String(value)
            + (stats.metric == 2 ? " seconds" : "")
          RoundedRectangle(cornerRadius: 4).fill(
            value == 0
              ? Color.secondary.opacity(0.14)
              : Color.teal.opacity(min(1, 0.28 + Double(value) / (stats.metric == 2 ? 3600 : 8)))
          )
          .frame(width: 26, height: 17).opacity(date > today ? 0 : 1).help(label)
          .accessibilityLabel(label)
        }
      }.frame(height: 143)
      Text("13 weeks · Monday at top · Stronger color means more activity").font(.caption)
        .foregroundStyle(.secondary)
      Divider()
      SwiftUI.Toggle("Reset after two minutes without input", isOn: $stats.idle)
      Text("Estimates time away. Reading or watching a video can count as idle.").font(.caption)
        .foregroundStyle(.secondary)
      Text("Sound pack").font(.headline)
      let packs = ["Minimal", "Nature", "Mechanical", "Silent"]
      segments(
        packs,
        selection: Binding(
          get: { packs.firstIndex(of: stats.pack) ?? 0 }, set: { stats.pack = packs[$0] }))
      ForEach(0..<3, id: \.self) { i in
        Picker(
          ["Start break", "Snooze", "Dismiss"][i],
          selection: Binding(get: { stats.choices[i] }, set: { stats.bind(i, $0) })
        ) {
          Text("Off").tag(0)
          ForEach(1...20, id: \.self) { n in
            Text((n > 10 ? "⇧⌥" : "⌥") + String((n - 1) % 10)).tag(n)
          }
        }
      }
      Text(
        stats.message.isEmpty
          ? "Global shortcuts override normal typing for the selected combinations." : stats.message
      ).font(.caption)
    }.padding(24).frame(width: 460)
  }
}
