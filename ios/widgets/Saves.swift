import WidgetKit
import SwiftUI

struct Run: Decodable { let name, foe, stage: String; let round, lp, gold, level, who: Int }
struct Summary: Decodable { let run: Run?; let got, total, wins, runs, duels, best, gold, top, favRuns, favId: Int; let next, fav: String }
struct SEntry: TimelineEntry { let date = Date(); let s: Summary? }
struct SProvider: TimelineProvider {
  var entry: SEntry { SEntry(s: shared?.string(forKey: "summary").flatMap { try? JSONDecoder().decode(Summary.self, from: Data($0.utf8)) }) }
  func placeholder(in c: Context) -> SEntry { entry }
  func getSnapshot(in c: Context, completion: @escaping (SEntry) -> Void) { completion(entry) }
  func getTimeline(in c: Context, completion: @escaping (Timeline<SEntry>) -> Void) { completion(Timeline(entries: [entry], policy: .after(Date().addingTimeInterval(900)))) }
}
struct Face: View {
  let id: Int
  var body: some View {
    if let p = Bundle.main.path(forResource: "s\(id)", ofType: "png"), let i = UIImage(contentsOfFile: p) { Image(uiImage: i).resizable().scaledToFit() }
  }
}
// one title, then as many lines as the size allows
struct Lines: View {
  @Environment(\.widgetFamily) var family
  let title: String
  let lines: [String]
  var face: Int = -1
  var progress: Double? = nil
  var body: some View {
    switch family {
    case .accessoryInline: Text("\(title) · \(lines.first ?? "")")
    case .accessoryCircular:
      if let p = progress { Gauge(value: p) { Text("\(Int(p * 100))%") }.gaugeStyle(.accessoryCircularCapacity) } else if face >= 0 { Face(id: face) } else { Text(lines.first ?? "").font(.caption2).multilineTextAlignment(.center) }
    case .accessoryRectangular: VStack(alignment: .leading) { Text(title).font(.headline); ForEach(lines.prefix(2), id: \.self) { Text($0).font(.caption2).lineLimit(1) } }
    default:
      let big = family != .systemSmall && family != .systemMedium
      HStack(alignment: .top) {
        VStack(alignment: .leading, spacing: 4) {
          Text(title).font(.headline).foregroundStyle(gold).lineLimit(2)
          ForEach(lines.prefix(big ? 8 : 4), id: \.self) { Text($0).font(big ? .body : .caption).lineLimit(big ? 3 : 1).minimumScaleFactor(0.7) }
          if let p = progress { ProgressView(value: p).tint(gold) }
          Spacer(minLength: 0)
        }
        Spacer(minLength: 0)
        if face >= 0 && family != .systemSmall { Face(id: face).frame(maxWidth: big ? 110 : 80) }
      }
    }
  }
}
func lines(_ kind: String, _ s: Summary) -> Lines {
  switch kind {
  case "run":
    guard let r = s.run else { return Lines(title: "No run", lines: ["Start one in the app"]) }
    return Lines(title: r.name, lines: [r.stage == "complete" ? "Run completed" : "Duel \(r.round) vs \(r.foe)", "LP \(r.lp)", "Coins \(r.gold)", "Challenge level \(r.level)"], face: r.who)
  case "goals": return Lines(title: "Card sleeves", lines: ["\(s.got) of \(s.total)", "Next: \(s.next)"], progress: Double(s.got) / Double(max(s.total, 1)))
  case "records": return Lines(title: "Records", lines: ["\(s.wins) runs won of \(s.runs)", "\(s.duels) duels won", "Top challenge \(s.top)", "Best hit \(s.best)", "Most coins \(s.gold)"])
  default: return Lines(title: s.fav.isEmpty ? "Your duelist" : s.fav, lines: ["\(s.favRuns) recent runs"], face: s.favId)
  }
}
func saveWidget(_ kind: String, _ name: String) -> some WidgetConfiguration {
  StaticConfiguration(kind: kind, provider: SProvider()) { e in
    panel(Group { if let s = e.s { lines(kind, s) } else { Text("Open the app once") } })
  }.configurationDisplayName(name).supportedFamilies(allFamilies)
}
struct RunWidget: Widget { var body: some WidgetConfiguration { saveWidget("run", "Current run") } }
struct GoalsWidget: Widget { var body: some WidgetConfiguration { saveWidget("goals", "Card sleeves") } }
struct RecordsWidget: Widget { var body: some WidgetConfiguration { saveWidget("records", "Records") } }
struct DuelistWidget: Widget { var body: some WidgetConfiguration { saveWidget("duelist", "Favourite duelist") } }
struct SaveWidgets: WidgetBundle { var body: some Widget { RunWidget(); GoalsWidget(); RecordsWidget(); DuelistWidget() } }
