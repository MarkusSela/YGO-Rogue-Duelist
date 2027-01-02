import WidgetKit
import SwiftUI
import AppIntents

let store = UserDefaults.standard
func lp(_ p: Int) -> Int { store.object(forKey: "lp\(p)") as? Int ?? 8000 }

struct LPIntent: AppIntent {
  static var title: LocalizedStringResource = "Change LP"
  @Parameter(title: "Player") var player: Int
  @Parameter(title: "Delta") var delta: Int
  init() {}
  init(_ p: Int, _ d: Int) { player = p; delta = d }
  func perform() async throws -> some IntentResult {
    store.set(delta == 0 ? 8000 : max(0, lp(player) + delta), forKey: "lp\(player)")
    return .result()
  }
}
struct RollIntent: AppIntent {
  static var title: LocalizedStringResource = "Roll"
  @Parameter(title: "Coin") var coin: Bool
  init() {}
  init(coin: Bool) { self.coin = coin }
  func perform() async throws -> some IntentResult {
    store.set(coin ? (Bool.random() ? "Heads" : "Tails") : String(Int.random(in: 1...6)), forKey: coin ? "coin" : "die")
    return .result()
  }
}

struct Entry: TimelineEntry { let date = Date() }
struct Provider: TimelineProvider {
  func placeholder(in c: Context) -> Entry { Entry() }
  func getSnapshot(in c: Context, completion: @escaping (Entry) -> Void) { completion(Entry()) }
  func getTimeline(in c: Context, completion: @escaping (Timeline<Entry>) -> Void) { completion(Timeline(entries: [Entry()], policy: .never)) }
}
var allFamilies: [WidgetFamily] {
  var f: [WidgetFamily] = [.systemSmall, .systemMedium, .systemLarge, .accessoryCircular, .accessoryRectangular, .accessoryInline]
  #if compiler(>=6.4)
  if #available(iOS 27.0, *) { f.append(.systemExtraLargePortrait) }
  #endif
  return f
}
let gold = Color(red: 0.93, green: 0.76, blue: 0.33)
let night = Color(red: 0.06, green: 0.12, blue: 0.16)

struct LPView: View {
  @Environment(\.widgetFamily) var family
  var steps: [Int] {
    switch family {
    case .systemSmall: return [-500, 500]
    case .systemMedium: return [-1000, -100, 100, 500]
    default: return [-1000, -500, -100, 100, 500, 1000]
    }
  }
  func player(_ p: Int) -> some View {
    VStack(spacing: 4) {
      Text("\(lp(p))").font(.system(size: family == .systemSmall ? 24 : 34, weight: .black, design: .rounded)).foregroundStyle(gold).contentTransition(.numericText())
      HStack(spacing: 3) {
        ForEach(steps, id: \.self) { d in
          Button(intent: LPIntent(p, d)) { Text(d > 0 ? "+\(d)" : "\(d)").font(.caption2.bold()).minimumScaleFactor(0.6).lineLimit(1) }
        }
      }.tint(gold)
    }.frame(maxWidth: .infinity)
  }
  var body: some View {
    switch family {
    case .accessoryInline: Text("LP \(lp(1)) · \(lp(2))")
    case .accessoryCircular: VStack(spacing: 0) { Text("\(lp(1))"); Divider(); Text("\(lp(2))") }.font(.caption2.bold())
    case .accessoryRectangular: VStack(alignment: .leading) { Text("Life Points").font(.caption2); Text("P1  \(lp(1))"); Text("P2  \(lp(2))") }.font(.headline)
    case .systemMedium:
      VStack(spacing: 6) { HStack { player(1); player(2) }; Button("Reset P1", intent: LPIntent(1, 0)).font(.caption2) }
    default:
      VStack(spacing: 8) {
        player(1); Divider(); player(2)
        if family != .systemSmall { HStack { Button("Reset P1", intent: LPIntent(1, 0)); Button("Reset P2", intent: LPIntent(2, 0)) }.font(.caption) }
      }
    }
  }
}

struct DiceView: View {
  @Environment(\.widgetFamily) var family
  var die: String { store.string(forKey: "die") ?? "6" }
  var coin: String { store.string(forKey: "coin") ?? "Heads" }
  var big: CGFloat { family == .systemSmall || family == .systemMedium ? 44 : 90 }
  var dieBlock: some View {
    VStack { Image(systemName: "die.face.\(die).fill").font(.system(size: big)).foregroundStyle(.white); Button("Roll", intent: RollIntent(coin: false)) }
  }
  var coinBlock: some View {
    VStack {
      ZStack { Circle().fill(gold.gradient); Text(coin.prefix(1)).font(.system(size: big / 2, weight: .black)).foregroundStyle(night) }.frame(width: big, height: big)
      Button("Flip", intent: RollIntent(coin: true))
    }
  }
  var body: some View {
    switch family {
    case .accessoryInline: Text("Die \(die) · \(coin)")
    case .accessoryCircular: Image(systemName: "die.face.\(die)").font(.system(size: 34))
    case .accessoryRectangular: VStack(alignment: .leading) { Text("Die: \(die)"); Text("Coin: \(coin)") }.font(.headline)
    case .systemSmall, .systemMedium: HStack(spacing: 16) { dieBlock; coinBlock }.tint(gold)
    default: VStack(spacing: 30) { dieBlock; coinBlock }.tint(gold)
    }
  }
}

struct LPWidget: Widget {
  var body: some WidgetConfiguration {
    StaticConfiguration(kind: "lp", provider: Provider()) { _ in LPView().containerBackground(night.gradient, for: .widget).environment(\.colorScheme, .dark) }
      .configurationDisplayName("Life Points").description("LP counter for duels with real cards").supportedFamilies(allFamilies)
  }
}
struct DiceWidget: Widget {
  var body: some WidgetConfiguration {
    StaticConfiguration(kind: "dice", provider: Provider()) { _ in DiceView().containerBackground(night.gradient, for: .widget).environment(\.colorScheme, .dark) }
      .configurationDisplayName("Die and coin").description("Roll a die or flip a coin").supportedFamilies(allFamilies)
  }
}
@main struct YGOWidgetBundle: WidgetBundle {
  var body: some Widget { LPWidget(); DiceWidget(); DayWidget(); QuizWidget(); HandWidget(); UpdateWidget(); SaveWidgets().body }
}
