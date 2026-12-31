import SwiftUI

@main struct Quran30App: App {
    @StateObject private var store = Store()
    var body: some Scene {
        WindowGroup {
            ContentView().environmentObject(store)
                .frame(minWidth: 760, minHeight: 540)
        }
    }
}

struct ContentView: View {
    @EnvironmentObject var s: Store
    @State private var page = 0
    var body: some View {
        NavigationSplitView {
            List(1...30, id: \.self) { j in
                Button { Task { await s.load(j) } } label: {
                    HStack {
                        Text("Para \(j)").fontWeight(j == s.juz ? .bold : .regular)
                        Spacer()
                        if s.isDone(j) { Image(systemName: "checkmark.circle.fill") }
                    }.contentShape(Rectangle())
                }.buttonStyle(.plain)
            }
        } detail: {
            VStack(spacing: 14) {
                Picker("View", selection: $page) {
                    Text("Listen").tag(0); Text("Progress and rewards").tag(1)
                }.pickerStyle(.segmented).labelsHidden()
                if page == 1 { ProgressPage() } else {
                HStack(spacing: 32) {
                    stat("Day streak", s.streak(.day, need: 1))
                    stat("Week streak", s.streak(.weekOfYear, need: 7))
                    stat("Month streak", s.streak(.month, need: 30))
                    stat("Khatms", s.khatms)
                }
                Picker("Plan", selection: $s.weekly) {
                    Text("30 days (1 para a day)").tag(false)
                    Text("7 days (5 paras a day)").tag(true)
                }.pickerStyle(.segmented).onChange(of: s.weekly) { _ in s.objectWillChange.send() }
                if s.isRamadan { Text("Ramadan Mubarak. Complete your yearly khatm.").bold() }
                ProgressView(value: Double(s.log.count % 30), total: 30) {
                    Text("This khatm: \(s.log.count % 30) of 30. Today: \(s.today) of \(s.goal).")
                }
                reader
                HStack {
                    Button { s.play(s.index - 1) } label: { Image(systemName: "backward.fill") }
                    Button(s.playing ? "Pause" : "Play") { s.toggle() }
                        .keyboardShortcut(.space, modifiers: [])
                    Button { s.play(s.index + 1) } label: { Image(systemName: "forward.fill") }
                    Spacer()
                    Link("Open on Quran.com", destination: URL(string: "https://quran.com/juz/\(s.juz)")!)
                    Button("Mark para \(s.juz) done") { s.markDone() }
                    Button("Undo last") { s.undo() }
                }.disabled(s.ayahs.isEmpty)
                }
            }.padding(20)
            .background(s.theme.back)
        }
        .tint(s.theme.tint).preferredColorScheme(s.theme.scheme)
        .task { await s.load(s.juz) }
    }

    @ViewBuilder var reader: some View {
        if s.ayahs.indices.contains(s.index) {
            let a = s.ayahs[s.index]
            Text("\(a.surah.englishName), ayah \(a.numberInSurah) (\(s.index + 1) of \(s.ayahs.count))")
            ScrollView {
                Text(a.text).font(.system(size: 34)).lineSpacing(14)
                    .multilineTextAlignment(.center).frame(maxWidth: .infinity)
                    .textSelection(.enabled)
            }
        } else {
            Text(s.message).frame(maxHeight: .infinity)
        }
    }

    func stat(_ title: String, _ value: Int) -> some View {
        VStack {
            Text("\(value)").font(.system(size: 30, weight: .semibold, design: .rounded))
            Text(title).foregroundStyle(.secondary)
        }
    }
}
