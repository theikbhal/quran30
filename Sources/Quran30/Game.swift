import SwiftUI
import Charts

struct Theme { let name: String; let cost: Int; let tint: Color; let back: Color; let scheme: ColorScheme }
let themes = [
    Theme(name: "Emerald", cost: 0, tint: Color(red: 0.05, green: 0.45, blue: 0.35), back: Color(red: 0.95, green: 0.98, blue: 0.96), scheme: .light),
    Theme(name: "Night", cost: 0, tint: Color(red: 0.93, green: 0.76, blue: 0.35), back: Color(red: 0.07, green: 0.09, blue: 0.16), scheme: .dark),
    Theme(name: "Sand", cost: 100, tint: Color(red: 0.55, green: 0.35, blue: 0.12), back: Color(red: 0.96, green: 0.91, blue: 0.80), scheme: .light),
    Theme(name: "Ocean", cost: 200, tint: Color(red: 0.35, green: 0.80, blue: 0.90), back: Color(red: 0.02, green: 0.18, blue: 0.27), scheme: .dark)
]

func dayKey(_ d: Date) -> String {
    let f = DateFormatter()
    f.locale = Locale(identifier: "en_US_POSIX")
    f.dateFormat = "yyyy-MM-dd"
    return f.string(from: d)
}
func clock(_ s: Int) -> String { "\(s / 3600)h \(s % 3600 / 60)m" }

extension Store {
    var theme: Theme { themes.first { $0.name == themeName } ?? themes[0] }
    var totalSeconds: Int { time.values.reduce(0, +) }
    var bestDayStreak: Int {
        let cal = Calendar.current
        var best = 0, run = 0
        var last: Date?
        for d in Set(log.map { cal.startOfDay(for: $0.date) }).sorted() {
            run = last.flatMap { cal.date(byAdding: .day, value: 1, to: $0) } == d ? run + 1 : 1
            best = max(best, run); last = d
        }
        return best
    }
    var badges: [(name: String, icon: String, earned: Bool)] {
        [("First para", "star.fill", !log.isEmpty),
         ("7-day streak", "flame.fill", bestDayStreak >= 7),
         ("30-day streak", "crown.fill", bestDayStreak >= 30),
         ("First khatm", "book.fill", khatms >= 1),
         ("10 hours listened", "headphones", totalSeconds >= 36000),
         ("12 khatms", "trophy.fill", khatms >= 12)]
    }
    var points: Int { log.count * 100 + totalSeconds / 60 }
    var level: Int { points / 1000 + 1 }
    var coins: Int {
        let earned = log.count * 10 + badges.filter(\.earned).count * 50
        let spent = themes.filter { owned.contains($0.name) }.reduce(0) { $0 + $1.cost }
        return max(0, earned - spent)
    }
    // Full after a para; drops 25 for each whole day missed. Never blocks listening.
    var energy: Int {
        guard let last = log.last?.date else { return 100 }
        let cal = Calendar.current
        let days = cal.dateComponents([.day], from: cal.startOfDay(for: last), to: cal.startOfDay(for: Date())).day ?? 0
        return max(0, 100 - max(0, days - 1) * 25)
    }
    func choose(_ t: Theme) {
        if t.cost > 0 && !owned.contains(t.name) {
            guard coins >= t.cost else { return }
            owned.append(t.name)
        }
        themeName = t.name
    }
}

struct ProgressPage: View {
    @EnvironmentObject var s: Store
    var days: [Date] {
        (0..<7).reversed().map { Calendar.current.date(byAdding: .day, value: -$0, to: Date())! }
    }
    func total(_ unit: Calendar.Component) -> String {
        guard let i = Calendar.current.dateInterval(of: unit, for: Date()) else { return "" }
        let paras = s.log.filter { i.contains($0.date) }.count
        let keys = s.time.filter { k, _ in
            let f = DateFormatter(); f.locale = Locale(identifier: "en_US_POSIX"); f.dateFormat = "yyyy-MM-dd"
            return f.date(from: k).map { i.contains($0) } ?? false
        }
        return "\(paras) paras, \(clock(keys.values.reduce(0, +)))"
    }
    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 16) {
                Text("Level \(s.level): \(s.points) points, \(s.coins) coins").font(.title2.bold())
                ProgressView(value: Double(s.energy), total: 100) { Text("Energy \(s.energy)%") }
                Text("Today: \(clock(s.time[dayKey(Date())] ?? 0))")
                Text("This week: \(total(.weekOfYear))")
                Text("This month: \(total(.month))")
                Text("All time: \(s.log.count) paras, \(clock(s.totalSeconds))")
                Chart(days, id: \.self) { d in
                    BarMark(x: .value("Day", d, unit: .day), y: .value("Minutes", (s.time[dayKey(d)] ?? 0) / 60))
                }.frame(height: 160)
                Text("Badges").font(.headline)
                LazyVGrid(columns: [GridItem(.adaptive(minimum: 130))]) {
                    ForEach(s.badges, id: \.name) { b in
                        VStack { Image(systemName: b.icon).font(.largeTitle); Text(b.name) }
                            .foregroundStyle(b.earned ? s.theme.tint : .secondary)
                            .opacity(b.earned ? 1 : 0.4).padding(8)
                    }
                }
                Text("Themes").font(.headline)
                HStack {
                    ForEach(themes, id: \.name) { t in
                        let have = t.cost == 0 || s.owned.contains(t.name)
                        Button(have ? t.name : "\(t.name) (\(t.cost) coins)") { s.choose(t) }
                            .disabled(!have && s.coins < t.cost)
                    }
                }
            }.frame(maxWidth: .infinity, alignment: .leading)
        }
    }
}
