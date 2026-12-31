import AVFoundation
import SwiftUI

struct Ayah: Decodable {
    struct Surah: Decodable { let englishName: String }
    let number: Int
    let text: String
    let audio: String
    let numberInSurah: Int
    let surah: Surah
}
private struct Response: Decodable {
    struct Juz: Decodable { let ayahs: [Ayah] }
    let data: Juz
}
struct Entry: Codable { let juz: Int; let date: Date }

@MainActor final class Store: ObservableObject {
    @Published var log: [Entry] = [] { didSet { save() } }
    @Published var juz = 1
    @Published var ayahs: [Ayah] = []
    @Published var index = 0
    @Published var playing = false
    @Published var message = ""
    @AppStorage("weekly") var weekly = false

    @Published var time = UserDefaults.standard.dictionary(forKey: "time") as? [String: Int] ?? [:]
    @Published var themeName = UserDefaults.standard.string(forKey: "theme") ?? "Emerald" {
        didSet { UserDefaults.standard.set(themeName, forKey: "theme") }
    }
    @Published var owned = UserDefaults.standard.stringArray(forKey: "owned") ?? [] {
        didSet { UserDefaults.standard.set(owned, forKey: "owned") }
    }
    private let player = AVPlayer()
    private var observer: NSObjectProtocol?
    private var heard = Set<Int>()
    private let cal = Calendar.current

    init() {
        if let d = UserDefaults.standard.data(forKey: "log"),
           let l = try? JSONDecoder().decode([Entry].self, from: d) { log = l }
        juz = nextJuz
        Task { [weak self] in
            while self != nil {
                try? await Task.sleep(nanoseconds: 1_000_000_000)
                self?.tick()
            }
        }
    }
    private func tick() {
        guard player.timeControlStatus == .playing else { return }
        time[dayKey(Date()), default: 0] += 1
        UserDefaults.standard.set(time, forKey: "time")
    }
    private func save() {
        UserDefaults.standard.set(try? JSONEncoder().encode(log), forKey: "log")
    }

    var nextJuz: Int { (log.last?.juz ?? 0) % 30 + 1 }
    var goal: Int { weekly ? 5 : 1 }
    var today: Int { log.filter { cal.isDateInToday($0.date) }.count }
    var khatms: Int { log.count / 30 }
    var isRamadan: Bool {
        Calendar(identifier: .islamicUmmAlQura).component(.month, from: Date()) == 9
    }
    func isDone(_ j: Int) -> Bool {
        log.suffix(log.count % 30).contains { $0.juz == j }
    }

    // A period counts when it holds at least `need` paras.
    // The current period does not break the streak while still open.
    func streak(_ unit: Calendar.Component, need: Int) -> Int {
        func start(_ d: Date) -> Date { cal.dateInterval(of: unit, for: d)!.start }
        let counts = Dictionary(grouping: log) { start($0.date) }.mapValues(\.count)
        func previous(_ d: Date) -> Date { start(cal.date(byAdding: unit, value: -1, to: d)!) }
        var p = start(Date())
        if counts[p, default: 0] < need { p = previous(p) }
        var n = 0
        while counts[p, default: 0] >= need { n += 1; p = previous(p) }
        return n
    }

    func load(_ j: Int, autoplay: Bool = false) async {
        player.pause()
        juz = j; playing = false; ayahs = []; heard = []; message = "Loading…"
        index = UserDefaults.standard.integer(forKey: "pos\(j)")
        do {
            let url = URL(string: "https://api.alquran.cloud/v1/juz/\(j)/ar.alafasy")!
            let (data, _) = try await URLSession.shared.data(from: url)
            let result = try JSONDecoder().decode(Response.self, from: data)
            guard juz == j else { return }
            ayahs = result.data.ayahs
            message = ""
            if index >= ayahs.count { index = 0 }
            // Ayahs before a saved position were heard in an earlier session.
            heard = Set(0..<index)
            if autoplay { play(index) }
        } catch {
            message = "Could not load. Check your internet, then pick the para again."
        }
    }

    func play(_ i: Int) {
        guard ayahs.indices.contains(i), let url = URL(string: ayahs[i].audio) else { return }
        index = i; playing = true
        UserDefaults.standard.set(i, forKey: "pos\(juz)")
        let item = AVPlayerItem(url: url)
        if let observer { NotificationCenter.default.removeObserver(observer) }
        observer = NotificationCenter.default.addObserver(
            forName: .AVPlayerItemDidPlayToEndTime, object: item, queue: .main
        ) { [weak self] _ in
            Task { @MainActor in self?.finishedAyah() }
        }
        player.replaceCurrentItem(with: item)
        player.play()
    }
    func toggle() {
        if playing { player.pause(); playing = false }
        else if player.currentItem == nil || ayahs.isEmpty
            || (player.currentItem?.asset as? AVURLAsset)?.url.absoluteString != ayahs[index].audio {
            play(index)
        } else { player.play(); playing = true }
    }
    private func finishedAyah() {
        heard.insert(index)
        if index + 1 < ayahs.count { play(index + 1); return }
        playing = false
        UserDefaults.standard.set(0, forKey: "pos\(juz)")
        // Auto-complete only if (nearly) the whole para was played, not skipped.
        if heard.count >= ayahs.count * 9 / 10 {
            markDone()
            if today < goal { Task { await load(nextJuz, autoplay: true) } }
        }
    }
    func markDone() {
        if log.contains(where: { $0.juz == juz && cal.isDateInToday($0.date) }) { return }
        log.append(Entry(juz: juz, date: Date()))
    }
    func undo() { if !log.isEmpty { log.removeLast() } }
}
