import WidgetKit
import SwiftUI

// SideStore renames app groups and lists the real ones under ALTAppGroups
let shared = UserDefaults(suiteName: (Bundle.main.object(forInfoDictionaryKey: "ALTAppGroups") as? [String])?.first ?? "group.io.github.markussela.ygorogue")

struct VEntry: TimelineEntry { let date = Date(); let latest: String?; let mine: String
  var newer: Bool { latest.map { $0.compare(mine, options: .numeric) == .orderedDescending } ?? false } }
struct VProvider: TimelineProvider {
  var mine: String { shared?.string(forKey: "game") ?? "?" }
  func placeholder(in c: Context) -> VEntry { VEntry(latest: nil, mine: mine) }
  func getSnapshot(in c: Context, completion: @escaping (VEntry) -> Void) { completion(placeholder(in: c)) }
  func getTimeline(in c: Context, completion: @escaping (Timeline<VEntry>) -> Void) {
    let u = URL(string: "https://api.github.com/repos/Thronior/ygo-rogue-duelist/releases/latest")!
    URLSession.shared.dataTask(with: u) { d, _, _ in
      let j = d.flatMap { try? JSONSerialization.jsonObject(with: $0) } as? [String: Any]
      let v = (j?["tag_name"] as? String).map { String($0.dropFirst()) }
      completion(Timeline(entries: [VEntry(latest: v, mine: mine)], policy: .after(Date().addingTimeInterval(6 * 3600))))
    }.resume()
  }
}
struct VView: View {
  @Environment(\.widgetFamily) var family
  let e: VEntry
  var status: String { e.latest == nil ? "Offline" : e.newer ? "\(e.latest!) available" : "Up to date" }
  var body: some View {
    switch family {
    case .accessoryInline: Text("Rogue \(e.mine): \(status)")
    case .accessoryCircular: VStack { Image(systemName: e.newer ? "arrow.down.circle.fill" : "checkmark.circle"); Text(e.mine).font(.caption2) }
    default:
      VStack(spacing: 6) {
        Image(systemName: e.newer ? "arrow.down.circle.fill" : "checkmark.seal.fill").font(family == .accessoryRectangular ? .body : .largeTitle).foregroundStyle(gold)
        Text(status).font(.headline).multilineTextAlignment(.center)
        Text("Installed \(e.mine)").font(.caption)
        if family == .systemLarge, e.newer { Text("Tap to update. Your save is backed up first.").font(.caption2).multilineTextAlignment(.center) }
      }
    }
  }
}
struct UpdateWidget: Widget {
  var body: some WidgetConfiguration {
    StaticConfiguration(kind: "update", provider: VProvider()) { e in panel(VView(e: e)).widgetURL(URL(string: "ygorogue://update")) }
      .configurationDisplayName("Game updates").supportedFamilies(allFamilies)
  }
}
