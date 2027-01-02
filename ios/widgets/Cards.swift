import WidgetKit
import SwiftUI
import AppIntents

struct Card: Decodable, Hashable { let id: Int; let n: String; let k: Int; let r: Int }
let cards: [Card] = {
  guard let u = Bundle.main.url(forResource: "cards", withExtension: "json"), let d = try? Data(contentsOf: u) else { return [] }
  return (try? JSONDecoder().decode([Card].self, from: d)) ?? []
}()
struct Seeded: RandomNumberGenerator {
  var s: UInt64
  mutating func next() -> UInt64 { s &+= 0x9E3779B97F4A7C15; var z = s; z = (z ^ (z >> 30)) &* 0xBF58476D1CE4E5B9; z = (z ^ (z >> 27)) &* 0x94D049BB133111EB; return z ^ (z >> 31) }
}
var today: Int { Int(Date().timeIntervalSince1970 + Double(TimeZone.current.secondsFromGMT())) / 86400 }
let rarityNames = ["Common", "Rare", "Super Rare", "Ultra Rare", "Secret"]

// foil like the printed rarities: Rare glint, Super holo art, Ultra gold name, Secret full rainbow
struct Foil: View {
  let r: Int
  var rainbow: some View { LinearGradient(colors: [.red, .yellow, .green, .cyan, .blue, .purple, .red], startPoint: .topLeading, endPoint: .bottomTrailing) }
  var body: some View {
    GeometryReader { g in
      ZStack {
        if r >= 2 { rainbow.opacity(0.35).frame(width: g.size.width * 0.78, height: g.size.height * 0.53).position(x: g.size.width / 2, y: g.size.height * 0.45) }
        if r >= 3 { Color.yellow.opacity(0.4).frame(width: g.size.width * 0.8, height: g.size.height * 0.07).position(x: g.size.width * 0.45, y: g.size.height * 0.068) }
        if r >= 4 { rainbow.opacity(0.25) }
        if r >= 1 { LinearGradient(stops: [.init(color: .clear, location: 0.33), .init(color: .white.opacity(0.5), location: 0.46), .init(color: .clear, location: 0.6)], startPoint: .topLeading, endPoint: .bottomTrailing) }
      }.blendMode(.screen)
    }
  }
}
struct CardView: View {
  let c: Card
  var blank = false
  var body: some View {
    let path = Bundle.main.path(forResource: "\(c.id)\(blank ? "b" : "")", ofType: "jpg") ?? ""
    Image(uiImage: UIImage(contentsOfFile: path) ?? UIImage()).resizable().aspectRatio(288.0 / 420, contentMode: .fit)
      .overlay { if !blank { Foil(r: c.r) } }.clipShape(RoundedRectangle(cornerRadius: 3))
  }
}

struct DayProvider: TimelineProvider {
  func placeholder(in c: Context) -> Entry { Entry() }
  func getSnapshot(in c: Context, completion: @escaping (Entry) -> Void) { completion(Entry()) }
  func getTimeline(in c: Context, completion: @escaping (Timeline<Entry>) -> Void) { completion(Timeline(entries: [Entry()], policy: .after(Date().addingTimeInterval(3600)))) }
}

struct DayView: View {
  @Environment(\.widgetFamily) var family
  var c: Card { cards[(today * 7919) % cards.count] }
  var info: some View {
    VStack(alignment: .leading, spacing: 4) { Text("Card of the day").font(.caption2).foregroundStyle(gold); Text(c.n).font(.headline); Text(rarityNames[c.r]).font(.caption) }
  }
  var body: some View {
    if cards.isEmpty { Text("No cards") } else {
      switch family {
      case .accessoryInline: Text(c.n)
      case .accessoryCircular: CardView(c: c)
      case .accessoryRectangular: HStack { CardView(c: c); info }
      case .systemSmall: CardView(c: c)
      case .systemMedium: HStack { CardView(c: c); info; Spacer() }
      case .systemLarge: VStack { CardView(c: c); info }
      default:
        VStack { CardView(c: c); info; HStack { ForEach(1..<3) { CardView(c: cards[((today - $0) * 7919) % cards.count]) } } }
      }
    }
  }
}

struct Quiz {
  let answer: Card
  let options: [Card]
  init() {
    var g = Seeded(s: UInt64(today * 1000 + store.integer(forKey: "round")))
    let a = cards.randomElement(using: &g)!
    // monsters only with monsters, spells and traps together
    let others = cards.filter { $0.id != a.id && ($0.k == 0) == (a.k == 0) }.shuffled(using: &g)
    answer = a
    options = ([a] + others.prefix(2)).shuffled(using: &g)
  }
}
struct AnswerIntent: AppIntent {
  static var title: LocalizedStringResource = "Answer"
  @Parameter(title: "Card") var card: Int
  init() {}
  init(_ c: Int) { card = c }
  func perform() async throws -> some IntentResult {
    if store.integer(forKey: "pick") == 0 {
      store.set(card, forKey: "pick")
      store.set(card == Quiz().answer.id ? store.integer(forKey: "streak") + 1 : 0, forKey: "streak")
    }
    return .result()
  }
}
struct NextIntent: AppIntent {
  static var title: LocalizedStringResource = "Next card"
  func perform() async throws -> some IntentResult {
    store.set(store.integer(forKey: "round") + 1, forKey: "round"); store.set(0, forKey: "pick"); return .result()
  }
}
struct QuizView: View {
  @Environment(\.widgetFamily) var family
  var pick: Int { store.integer(forKey: "pick") }
  var streak: Int { store.integer(forKey: "streak") }
  func tint(_ o: Card, _ q: Quiz) -> Color { pick == 0 ? gold : o == q.answer ? .green : o.id == pick ? .red : .gray }
  var footer: some View { HStack { Text("Streak \(streak)").font(.caption.bold()); if pick != 0 { Button("Next", intent: NextIntent()).font(.caption) } } }
  var body: some View {
    if cards.count < 3 { Text("No cards") } else {
      let q = Quiz()
      switch family {
      case .accessoryInline: Text("Card quiz streak \(streak)")
      case .accessoryCircular: VStack { Image(systemName: "questionmark.app"); Text("\(streak)") }
      case .accessoryRectangular: VStack(alignment: .leading) { Text("Guess the card"); Text("Streak \(streak)") }
      case .systemMedium:
        HStack {
          CardView(c: q.answer, blank: pick == 0)
          VStack(spacing: 3) {
            ForEach(q.options, id: \.self) { o in Button(intent: AnswerIntent(o.id)) { Text(o.n).font(.caption2).lineLimit(2).frame(maxWidth: .infinity) }.tint(tint(o, q)) }
            footer
          }
        }
      default:
        VStack(spacing: 10) {
          Text(q.answer.n).font(.headline).multilineTextAlignment(.center)
          HStack(spacing: 6) {
            ForEach(q.options, id: \.self) { o in
              Button(intent: AnswerIntent(o.id)) { CardView(c: o, blank: pick == 0).padding(2).background(pick == 0 ? .clear : tint(o, q)) }.buttonStyle(.plain)
            }
          }
          footer
        }
      }
    }
  }
}

struct DealIntent: AppIntent {
  static var title: LocalizedStringResource = "Draw again"
  func perform() async throws -> some IntentResult { store.set(store.integer(forKey: "deal") + 1, forKey: "deal"); return .result() }
}
struct HandView: View {
  @Environment(\.widgetFamily) var family
  var hand: [Card] { var g = Seeded(s: UInt64(store.integer(forKey: "deal") + 5)); return Array(cards.shuffled(using: &g).prefix(5)) }
  var row: some View { HStack(spacing: 3) { ForEach(hand, id: \.self) { CardView(c: $0) } } }
  var draw: some View { Button("Draw again", intent: DealIntent()).font(.caption).tint(gold) }
  var body: some View {
    switch family {
    case .accessoryInline: Text(hand.first?.n ?? "Opening hand")
    case .accessoryCircular: Button(intent: DealIntent()) { Image(systemName: "rectangle.stack").font(.title) }
    case .accessoryRectangular: VStack(alignment: .leading) { ForEach(hand.prefix(3), id: \.self) { Text($0.n).font(.caption2).lineLimit(1) } }
    case .systemSmall: VStack { ZStack { ForEach(Array(hand.enumerated()), id: \.offset) { i, c in CardView(c: c).rotationEffect(.degrees(Double(i - 2) * 11)).offset(x: CGFloat(i - 2) * 18) } }; draw }
    case .systemMedium: VStack { row; draw }
    default: VStack(spacing: 8) { Text("Opening hand").font(.headline); row; ForEach(hand, id: \.self) { Text($0.n).font(.caption).lineLimit(1) }; draw }
    }
  }
}

func panel<V: View>(_ v: V) -> some View { v.containerBackground(night.gradient, for: .widget).environment(\.colorScheme, .dark).foregroundStyle(.white) }
struct DayWidget: Widget {
  var body: some WidgetConfiguration { StaticConfiguration(kind: "day", provider: DayProvider()) { _ in panel(DayView()) }.configurationDisplayName("Card of the day").supportedFamilies(allFamilies) }
}
struct QuizWidget: Widget {
  var body: some WidgetConfiguration { StaticConfiguration(kind: "quiz", provider: DayProvider()) { _ in panel(QuizView()) }.configurationDisplayName("Guess the card").supportedFamilies(allFamilies.filter { $0 != .systemSmall }) }
}
struct HandWidget: Widget {
  var body: some WidgetConfiguration { StaticConfiguration(kind: "hand", provider: Provider()) { _ in panel(HandView()) }.configurationDisplayName("Opening hand").supportedFamilies(allFamilies) }
}
