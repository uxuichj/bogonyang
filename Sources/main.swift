// 보고냥 — 보고 알려주는 픽셀 고양이 펫 (macOS)
// 빌드: xcrun swiftc -O -swift-version 5 DeskPet.swift -o DeskPet

import Cocoa
import SwiftUI
import Combine

// MARK: - 설정 모델

struct Reminder: Codable, Identifiable, Equatable {
    var id = UUID()
    var name: String = "새 보고"
    var type: String = "daily"
    var days: [String]? = nil
    var weekday: String? = nil
    var week: String? = nil
    var day: String? = nil
    var due: String? = nil
    var on_holiday: String? = nil
    var link: String? = nil
    var note: String? = nil
    var skip_if_due: [String]? = nil

    enum CodingKeys: String, CodingKey {
        case name, type, days, weekday, week, day, due, on_holiday, link, note, skip_if_due
    }

    init() {}

    init(from decoder: Decoder) throws {
        let c = try decoder.container(keyedBy: CodingKeys.self)
        name = (try? c.decode(String.self, forKey: .name)) ?? "보고"
        type = (try? c.decode(String.self, forKey: .type)) ?? "daily"
        days = try? c.decode([String].self, forKey: .days)
        weekday = try? c.decode(String.self, forKey: .weekday)
        week = try? c.decode(String.self, forKey: .week)
        if let s = try? c.decode(String.self, forKey: .day) { day = s }
        else if let n = try? c.decode(Int.self, forKey: .day) { day = String(n) }
        due = try? c.decode(String.self, forKey: .due)
        on_holiday = try? c.decode(String.self, forKey: .on_holiday)
        link = try? c.decode(String.self, forKey: .link)
        note = try? c.decode(String.self, forKey: .note)
        skip_if_due = try? c.decode([String].self, forKey: .skip_if_due)
    }
}

struct Config: Codable, Equatable {
    var title: String = "보고 리마인드"
    var notify_at: String = "16:50"
    var snooze_minutes: Int = 10
    var max_snooze: Int = 6
    var skip_after: String = "20:00"
    var cat: String = "cheese"
    var lunch_enabled: Bool = true
    var lunch_time: String = "11:40"
    var reminders: [Reminder] = []
    var holidays: [String] = []

    enum CodingKeys: String, CodingKey {
        case title, notify_at, snooze_minutes, max_snooze, skip_after, cat, lunch_enabled, lunch_time, reminders, holidays
    }

    init() {}

    init(from decoder: Decoder) throws {
        let c = try decoder.container(keyedBy: CodingKeys.self)
        title = (try? c.decode(String.self, forKey: .title)) ?? "보고 리마인드"
        notify_at = (try? c.decode(String.self, forKey: .notify_at)) ?? "16:50"
        snooze_minutes = (try? c.decode(Int.self, forKey: .snooze_minutes)) ?? 10
        max_snooze = (try? c.decode(Int.self, forKey: .max_snooze)) ?? 6
        skip_after = (try? c.decode(String.self, forKey: .skip_after)) ?? "20:00"
        cat = (try? c.decode(String.self, forKey: .cat)) ?? "cheese"
        lunch_enabled = (try? c.decode(Bool.self, forKey: .lunch_enabled)) ?? true
        lunch_time = (try? c.decode(String.self, forKey: .lunch_time)) ?? "11:40"
        reminders = (try? c.decode([Reminder].self, forKey: .reminders)) ?? []
        holidays = (try? c.decode([String].self, forKey: .holidays)) ?? []
    }
}

// MARK: - 점심 추천 (알파브라더스 서울지사 · 공항대로45길 71 기준 700m)

struct LunchPlace: Identifiable, Equatable {
    var id: String { name }
    let name: String
    let category: String
    let meters: Int
    let walk: Int

    var naverURL: URL? {
        let q = "\(name) 서울 강서구".addingPercentEncoding(withAllowedCharacters: .urlPathAllowed) ?? name
        return URL(string: "https://map.naver.com/p/search/\(q)")
    }
}

let LUNCH_PLACES: [LunchPlace] = [
    LunchPlace(name: "콩두 본점", category: "한식", meters: 40, walk: 1),
    LunchPlace(name: "박가부대찌개", category: "부대찌개", meters: 150, walk: 3),
    LunchPlace(name: "등촌샤브칼국수 가양역점", category: "샤브칼국수", meters: 170, walk: 3),
    LunchPlace(name: "라향각 마라탕", category: "마라탕", meters: 170, walk: 3),
    LunchPlace(name: "만복식당", category: "한식", meters: 180, walk: 3),
    LunchPlace(name: "수정식당", category: "백반", meters: 190, walk: 4),
    LunchPlace(name: "앤드버거", category: "버거", meters: 190, walk: 4),
    LunchPlace(name: "해정가", category: "해장국", meters: 200, walk: 4),
    LunchPlace(name: "코끼리한상", category: "한식 정식", meters: 210, walk: 4),
    LunchPlace(name: "황비홍마라탕 가양점", category: "마라탕", meters: 220, walk: 4),
    LunchPlace(name: "등촌최월선칼국수", category: "칼국수", meters: 230, walk: 4),
    LunchPlace(name: "냐항바바바", category: "쌀국수", meters: 230, walk: 4),
    LunchPlace(name: "포바오 본점", category: "쌀국수", meters: 230, walk: 4),
    LunchPlace(name: "윤카츠", category: "돈가스", meters: 240, walk: 4),
    LunchPlace(name: "티아낭", category: "쌀국수", meters: 250, walk: 5),
    LunchPlace(name: "취선", category: "중식", meters: 290, walk: 5),
    LunchPlace(name: "개성손만두 등촌점", category: "만두", meters: 310, walk: 6),
    LunchPlace(name: "오복순대국", category: "순대국", meters: 330, walk: 6),
    LunchPlace(name: "통통김밥", category: "분식", meters: 340, walk: 6),
    LunchPlace(name: "SLB샐러드 가양점", category: "샐러드", meters: 350, walk: 6),
    LunchPlace(name: "명동칼국수 등촌점", category: "칼국수", meters: 350, walk: 6),
    LunchPlace(name: "가양김치찌개", category: "김치찌개", meters: 410, walk: 8),
    LunchPlace(name: "대한국수", category: "국수", meters: 500, walk: 9),
    LunchPlace(name: "김가네 가양역점", category: "분식", meters: 510, walk: 10),
    LunchPlace(name: "전주명가콩나물해장국", category: "콩나물해장국", meters: 510, walk: 10),
    LunchPlace(name: "천희수타면", category: "중식", meters: 560, walk: 10),
    LunchPlace(name: "김밥마리야", category: "분식", meters: 600, walk: 11),
    LunchPlace(name: "써브웨이 가양역점", category: "샌드위치", meters: 610, walk: 11),
    LunchPlace(name: "화곡미담분식 강서구청점", category: "분식", meters: 620, walk: 12),
    LunchPlace(name: "쓰부 화곡본점", category: "중식", meters: 680, walk: 13)
]

// 고양이가 들어갈 때 남기는 응원 한마디
let CHEERS = [
    "오늘도 파이팅이다냥!",
    "오늘도 응원한다냥!",
    "충분히 잘하고 있다냥!",
    "조금만 더 힘내자냥!",
    "오늘도 수고 많았다냥!",
    "너는 최고다냥!",
    "물 한 잔 마시고 하자냥!",
    "오늘 하루도 멋지다냥!"
]
func cheer() -> String { CHEERS.randomElement() ?? "오늘도 파이팅이다냥!" }

// MARK: - 날짜 계산

let cal: Calendar = {
    var c = Calendar(identifier: .gregorian)
    c.timeZone = TimeZone.current
    return c
}()
let WD: [String: Int] = ["sun": 1, "mon": 2, "tue": 3, "wed": 4, "thu": 5, "fri": 6, "sat": 7]
let WD_KEYS = ["mon", "tue", "wed", "thu", "fri", "sat", "sun"]
let WD_KO: [String: String] = ["mon": "월", "tue": "화", "wed": "수", "thu": "목", "fri": "금", "sat": "토", "sun": "일"]
let KO = ["일", "월", "화", "수", "목", "금", "토"]

func ymd(_ d: Date) -> String {
    let f = DateFormatter()
    f.calendar = cal
    f.locale = Locale(identifier: "en_US_POSIX")
    f.timeZone = TimeZone.current
    f.dateFormat = "yyyy-MM-dd"
    return f.string(from: d)
}
func day0(_ d: Date) -> Date { cal.startOfDay(for: d) }
func addDays(_ d: Date, _ n: Int) -> Date { cal.date(byAdding: .day, value: n, to: d)! }
func wdOf(_ d: Date) -> Int { cal.component(.weekday, from: d) }
func dateLabel(_ d: Date) -> String {
    "\(cal.component(.month, from: d))/\(cal.component(.day, from: d))(\(KO[wdOf(d) - 1]))"
}
func hm(_ s: String) -> Int? {
    let p = s.split(separator: ":")
    guard p.count == 2, let h = Int(p[0]), let m = Int(p[1]) else { return nil }
    return h * 60 + m
}
func isWorkday(_ d: Date, _ hol: [String]) -> Bool {
    let w = wdOf(d)
    return w != 1 && w != 7 && !hol.contains(ymd(d))
}
func prevWorkday(_ d: Date, _ hol: [String]) -> Date {
    var x = addDays(d, -1)
    while !isWorkday(x, hol) { x = addDays(x, -1) }
    return x
}

func nominalDates(_ r: Reminder, _ today: Date) -> [Date] {
    var out: [Date] = []
    switch r.type {
    case "daily":
        let days = (r.days ?? ["mon", "tue", "wed", "thu", "fri"]).compactMap { WD[$0] }
        if days.contains(wdOf(today)) { out.append(today) }
    case "weekly":
        let target = WD[r.weekday ?? "fri"] ?? 6
        for i in 0...14 {
            let d = addDays(today, i)
            if wdOf(d) == target { out.append(d) }
        }
    case "monthly":
        var comps = cal.dateComponents([.year, .month], from: today)
        comps.day = 1
        guard let thisFirst = cal.date(from: comps) else { break }
        for k in 0...1 {
            guard let first = cal.date(byAdding: .month, value: k, to: thisFirst),
                  let next = cal.date(byAdding: .month, value: 1, to: first) else { continue }
            let last = addDays(next, -1)
            if r.week == "last" {
                let target = WD[r.weekday ?? "fri"] ?? 6
                var d = last
                while wdOf(d) != target { d = addDays(d, -1) }
                out.append(d)
            } else if r.day == "last" {
                out.append(last)
            } else if let n = Int(r.day ?? "") {
                let lastDay = cal.component(.day, from: last)
                out.append(addDays(first, min(max(n, 1), lastDay) - 1))
            }
        }
    default:
        break
    }
    return out
}

/// 그날 알려야 하는 보고 목록
func dueOn(_ cfg: Config, _ date: Date) -> [Reminder] {
    let today = day0(date)
    let key = ymd(today)
    let hol = cfg.holidays
    let due = cfg.reminders.filter { r in
        nominalDates(r, today).contains { n in
            var eff = n
            if !isWorkday(n, hol) {
                if r.on_holiday == "previous_workday" { eff = prevWorkday(n, hol) } else { return false }
            }
            return ymd(eff) == key
        }
    }
    let names = due.map { $0.name }
    return due.filter { r in !(r.skip_if_due ?? []).contains { names.contains($0) } }
}

func parseHolidays(_ text: String) -> [String] {
    text.split(whereSeparator: { $0 == "\n" || $0 == "," || $0 == " " }).compactMap { part in
        let s = String(part).trimmingCharacters(in: .whitespaces)
        let ok = s.count == 10 && s.range(of: #"^\d{4}-\d{2}-\d{2}$"#, options: .regularExpression) != nil
        return ok ? s : nil
    }
}

struct UpItem: Identifiable {
    let id: String
    let date: Date
    let items: [Reminder]
}

func upcomingList(_ cfg: Config, from: Int, to: Int) -> [UpItem] {
    (from...to).compactMap { i in
        let d = addDays(day0(Date()), i)
        let l = dueOn(cfg, d)
        return l.isEmpty ? nil : UpItem(id: ymd(d), date: d, items: l)
    }
}

// MARK: - 상태 저장소

final class Store: ObservableObject {
    static let dir = FileManager.default.homeDirectoryForCurrentUser
        .appendingPathComponent("Library/Application Support/ReportReminder")
    static var file: URL { dir.appendingPathComponent("config.json") }

    @Published var config = Config()
    @Published var alerting = false
    @Published var snoozeCount = 0
    @Published var testMode = false
    var snoozeUntil: Date? = nil
    var lastMod: Date? = nil
    var lastDay = ""
    var onAlert: (() -> Void)?
    var onLunch: (() -> Void)?
    @Published var lunchPicks: [LunchPlace] = []

    var lunchShownDate: String {
        get { UserDefaults.standard.string(forKey: "lunchShownDate") ?? "" }
        set { UserDefaults.standard.set(newValue, forKey: "lunchShownDate") }
    }

    /// 30곳 중 2곳을 랜덤으로 (방금 나온 곳은 되도록 피해서)
    func rollLunch() {
        let prev = Set(lunchPicks.map { $0.name })
        var pool = LUNCH_PLACES.filter { !prev.contains($0.name) }
        if pool.count < 2 { pool = LUNCH_PLACES }
        lunchPicks = Array(pool.shuffled().prefix(2)).sorted { $0.meters < $1.meters }
    }

    var doneDate: String {
        get { UserDefaults.standard.string(forKey: "doneDate") ?? "" }
        set { objectWillChange.send(); UserDefaults.standard.set(newValue, forKey: "doneDate") }
    }
    var doneToday: Bool { doneDate == ymd(Date()) }
    var todayDue: [Reminder] { testMode ? config.reminders : dueOn(config, Date()) }

    init() { load() }

    func modDate() -> Date? {
        (try? FileManager.default.attributesOfItem(atPath: Store.file.path))?[.modificationDate] as? Date
    }

    func load() {
        if let data = try? Data(contentsOf: Store.file),
           let c = try? JSONDecoder().decode(Config.self, from: data) {
            config = c
        }
        lastMod = modDate()
    }

    func save(_ c: Config) {
        config = c
        try? FileManager.default.createDirectory(at: Store.dir, withIntermediateDirectories: true)
        let e = JSONEncoder()
        e.outputFormatting = [.prettyPrinted, .withoutEscapingSlashes]
        if let d = try? e.encode(c) { try? d.write(to: Store.file) }
        lastMod = modDate()
    }

    func tick() {
        if let m = modDate(), m != lastMod { load() }
        let now = Date()
        let key = ymd(now)
        if key != lastDay { lastDay = key; snoozeCount = 0; snoozeUntil = nil; if !testMode { alerting = false } }
        let mins = cal.component(.hour, from: now) * 60 + cal.component(.minute, from: now)
        // 점심 추천: 평일(쉬는 날 제외) 정해진 시각에 하루 한 번
        if config.lunch_enabled, !alerting, lunchShownDate != key,
           isWorkday(day0(now), config.holidays),
           let lt = hm(config.lunch_time), mins >= lt, mins < lt + 90 {
            lunchShownDate = key
            rollLunch()
            onLunch?()
        }
        guard !alerting, !doneToday, !todayDue.isEmpty,
              let at = hm(config.notify_at), mins >= at,
              mins < (hm(config.skip_after) ?? 24 * 60) else { return }
        if let s = snoozeUntil, now < s { return }
        alerting = true
        onAlert?()
    }

    func test() {
        testMode = true
        alerting = true
        onAlert?()
    }

    func snooze() {
        alerting = false
        testMode = false
        snoozeCount += 1
        snoozeUntil = Date().addingTimeInterval(Double(config.snooze_minutes) * 60)
    }

    func done() {
        if !testMode { doneDate = ymd(Date()) }
        testMode = false
        alerting = false
        snoozeUntil = nil
        snoozeCount = 0
    }

    func openLinks() {
        var seen = Set<String>()
        for r in todayDue {
            let l = (r.link ?? "").trimmingCharacters(in: .whitespaces)
            if !l.isEmpty, !seen.contains(l), let u = URL(string: l) {
                seen.insert(l)
                NSWorkspace.shared.open(u)
            }
        }
    }
}

// MARK: - 픽셀 고양이 그림

let SPRITES: [String: [String]] = [
    "sit": [
        "..................oo..........",
        "........oo.......odxo.........",
        ".......odxo.....odpxo.........",
        ".......odxxoooooodxpxo........",
        ".......opxxxxxxxxxpxxo........",
        ".......odpxxxxxxxxxxxo........",
        ".......odxxxxxxxxxxxbxo.......",
        ".......odbxxxxxxxxbbbbo.......",
        ".......odbbbbbbbbbbbbbbo......",
        "......odbbbbbbbbbbbbbbbo......",
        "......odbbheebbbheebbbbo......",
        "......odbbeeebbbeeebbbbo......",
        "......odbbeffbbbeffbbbbo......",
        "......odqbbbbbbpllllqbdo......",
        "......odbbbbbbbllllllbo.......",
        ".......odbbbbbblllllbdo.......",
        "........odbbbbbbbllbdo........",
        "........odbbbbbbbbbbo.........",
        "........ozybbbbbbbbbo.........",
        ".......ozyyybbbbblllbo........",
        ".......ozyyybbblllllbo........",
        ".......odbbbbbblllllbo........",
        ".......odbbbbbbllllllo........",
        ".oo....odbbbbbbllllllo........",
        "ozyo..odbbbbbbblllllbo........",
        "ozyo.odbbbbbbbbblblldo........",
        "ozyooodbbbbbbbbbbbbdo.........",
        "ozyyyybbbbbbbbbbbbboo.........",
        ".ozzyybbbbbbbbbbbbbo..........",
        "..oozzzdddddddddlllo..........",
        "....ooooooooooooooo..........."
    ],
    "wave": [
        "..................oo..........",
        "........oo.......odxo.........",
        ".......odxo.....odpxo.........",
        ".......odxxoooooodxpxo........",
        ".......opxxxxxxxxxpxxo........",
        ".......odpxxxxxxxxxxxo........",
        ".......odxxxxxxxxxxxbxo.......",
        ".......odbxxxxxxxxbbbbo.......",
        ".......odbbbbbbbbbbbbbbo......",
        "......odbbbbbbbbbbbbbbboo.....",
        "......odbbheebbbheebbbbppo....",
        "......odbbeeebbbeeebbbbbpbo...",
        "......odbbeffbbbeffbbbbbbdo...",
        "......odqbbbbbbpllllqbbbbo....",
        "......odbbbbbbbllllllbbbbo....",
        ".......odbbbbbblllllbbbbdo....",
        "........odbbbbbbbllbbbbbo.....",
        "........odbbbbbbbbbbbbddo.....",
        "........ozybbbbbbbbbbdoo......",
        ".......ozyyybbbbblllbo........",
        ".......ozyyybbblllllbo........",
        ".......odbbbbbblllllbo........",
        ".......odbbbbbbllllllo........",
        ".oo....odbbbbbbllllllo........",
        "ozyo..odbbbbbbblllllbo........",
        "ozyo.odbbbbbbbbllllldo........",
        "ozyooodbbbbbbbbbblllo.........",
        "ozyyyybbbbbbbbbbbbddo.........",
        ".ozzyybbbbbbbbbbbboo..........",
        "..oozzzddddddddlllo...........",
        "....oooooooooooooo............"
    ],
    "crouch": [
        "....................................",
        "....................................",
        "....................................",
        "....................................",
        "....................................",
        "...oo..........oo...................",
        "..odxoooooooooodxo..................",
        "..odxxxxxxxxxxxxxo..................",
        "..opxxxxxxxxxxxpxo..................",
        "..opxxxxxxxxxxxpxo............oo....",
        "..odbxxxxxxxxxxbbo...........ozyo...",
        ".odbbbbbxxxxbbbbbbo..........ozyo...",
        ".odbbbbbbbbbbbbbbbo..........ozyo...",
        ".odbbbbbbbbbbbbbbboooo.......ozyzo..",
        ".odbbehbbbbbbehbbbbyyyoo.....ozzo...",
        ".odbbeebbbbbbeebbbbyyyyyoo..ozyo....",
        ".odbbeeblpllbeebbbbyyyyyyyoozyzo....",
        ".odqbbbllllllbbbqbbbbbbbbbbzzzo.....",
        "..odbbbllllllbbbbbbbbbbbbbdooo......",
        "...odbbbllllbbbbbllllbbbbboo........",
        "....odbbbbbbbbbblllllbbbbbo.........",
        ".....oddddddbddlllllbbbbbbo.........",
        "......oooooodooodddddddddzo.........",
        "...........ooo..oooooooooo..........",
        "....................................",
        "...................................."
    ],
    "leap": [
        "...o............o...................",
        "..odo..oooooo..odo..................",
        "..odxoodxxxxxoodxo..................",
        "..opxxxxxxxxxxxpxo.............oo...",
        "..opxxxxxxxxxxxpxo...........oozyo..",
        "..odxxxxxxxxxxxxbo..........ozyyzo..",
        ".odbbbxxxxxxxxbbbxo.oooo...ozyzzo...",
        ".odbbbbbbbbbbbbbbboozyyyooozyzoo....",
        ".odbbbbbbbbbbbbbbbbyyyyyyyzzzo......",
        ".odbbehbbbbbbehbbbbyyyyyyyooo.......",
        ".odbbeebbbbbbeebbbbyyyyyyzo.........",
        ".odbbeebbllbbeebbbbbbbbbbo..........",
        ".odqbbbllplllbbbqbbbbbbbdo..........",
        "..odbbbllllllbbbbbbbbbbbo...........",
        "..odbbbllllllbbbbbbbbbbbyo..........",
        "...odbbbbbbbbbbbbbbbdbbbyyo.........",
        "...ooddbbbbbbbbbbdddodbbbyyo........",
        "....oooddddddddddooo.odbbbyyo.......",
        ".......oooooooooo.....odbbbyyo......",
        ".......................odbbbyyo.....",
        "........................odbbbyyo....",
        ".........................odbbyyyo...",
        "..........................odbbzzo...",
        "...........................oddoo....",
        "............................oo......",
        "...................................."
    ],
    "air": [
        "....................................",
        "....................................",
        "...o............o...................",
        "..odo..oooooo..odo..................",
        "..odxoodxxxxxoodxo..................",
        "..opxxxxxxxxxxxpxo..................",
        "..opxxxxxxxxxxxpxo..............oo..",
        "..odxxxxxxxxxxxxbo............oozyo.",
        ".odbbbxxxxxxxxbbbxoooo.......ozyyzo.",
        ".odbbbbbbbbbbbbbbbbyyyooo..oozyzzo..",
        ".odbbbbbbbbbbbbbbbbyyyyyyoozyzzoo...",
        ".odbbehbbbbbbehbbbbyyyyyyyyyzoo.....",
        ".odbbeebbbbbbeebbbbbbbbbbbbbo.......",
        ".odbbeebbllbbeebbbbbbbbbbbbdo.......",
        ".odqbbbllplllbbbqbllllbbbbbo........",
        "..odbbbllllllbbbbbllllbbbbbyoooo....",
        "..odbbbllllllbbbbblllbddbbbbbyyyo...",
        "...odbbbbbbbbbbdddddddooddbbbbyzo...",
        "...ooddbbbbbbddooooooo..ooddbbbo....",
        "....oooddddddoo...........oodddo....",
        ".......oooooo...............ooo.....",
        "....................................",
        "....................................",
        "....................................",
        "....................................",
        "...................................."
    ],
    "land": [
        "....................................",
        "....................................",
        "....................................",
        "...oo..........oo...................",
        "..odxoooooooooodxo..................",
        "..odxxxxxxxxxxxxxo..................",
        "..opxxxxxxxxxxxpxo...........oo.....",
        "..opxxxxxxxxxxxpxo..........ozyo....",
        "..odbxxxxxxxxxxbbo..........ozzo....",
        ".odbbbbbxxxxbbbbbbo........ozyo.....",
        ".odbbbbbbbbbbbbbbbo........ozyo.....",
        ".odbbbbbbbbbbbbbbboooo....ozyzo.....",
        ".odbbehbbbbbbehbbbbyyyoo.ozyzo......",
        ".odbbeebbbbbbeebbbbyyyyyozyzo.......",
        ".odbbeeblpllbeebbbbbbbbbbyzo........",
        ".odqbbbllllllbbbqbbbbbbbbbo.........",
        "..odbbbllllllbbbbbbbbbbbbboo........",
        "...odbbbllllbbbbbbbbbbbbbbyyo.......",
        "....odbbbbbbbbbbbbbbbbbbbbyyo.......",
        ".....odddbbbbbbbdddddddddyyyo.......",
        "......ooodbbbbbbooooooooozyyo.......",
        "........odbbdbbbo.......ozyyo.......",
        "........odddodddo.......ozzzo.......",
        ".........ooo.ooo.........ooo........",
        "....................................",
        "...................................."
    ],
    "roll1": [
        "....................................",
        "....................................",
        "....................................",
        "....................................",
        "....................................",
        "...................oo..........oo...",
        "..................odxoooooooooodxo..",
        "......ooo....ooo.oodxxxxxxxxxxxxxo..",
        ".....opppo..opppozypxxxxxxxxxxxpxo..",
        ".....odbbo..odbbyyypxxxxxxxxxxxpxo..",
        ".....odbboooodbbbybbbxxxxxxxxxxbbo..",
        ".....odbbbbbbbbbbbbbbbbbxxxxbbbbbbo.",
        ".....odbbbbbbbbbbbbbbbbbbbbbbbbbbbo.",
        ".....odbbbblbbbbbbbbbbbbbbbbbbbbbbo.",
        ".....odbbblllbbbbbbbbbbbbbbbbbbbbbo.",
        ".....odbblllllbllbbbbkkbbbbbbkkbbbo.",
        ".....odbbllllllllbbbkbbklpllkbbkbbo.",
        ".oo..odbbblllllllbbqbbbllllllbbbqdo.",
        "ozyooodbbbbbbbbbbbbbbbbllllllbbbdo..",
        "ozzyyyddbbbbbbbbbbbbbbbbllllbbbdo...",
        ".oozzzooddbbbbbbbbbbddbbbbbbbbdo....",
        "...ooo..ooddddddddddooddddddddo.....",
        "..........oooooooooo..oooooooo......",
        "...................................."
    ],
    "roll2": [
        "....................................",
        "....................................",
        "....................................",
        "....................................",
        "....................................",
        "...................oo..........oo...",
        ".............ooo..odxoooooooooodxo..",
        "............opppo.odxxxxxxxxxxxxxo..",
        ".........oooodbbooopxxxxxxxxxxxpxo..",
        "......ooozyybbbbbyypxxxxxxxxxxxpxo..",
        ".....opppyyybbbbbybbbxxxxxxxxxxbbo..",
        ".....odbbbbbbbbbbbbbbbbbxxxxbbbbbbo.",
        ".....odbbbbbbbbbbbbbbbbbbbbbbbbbbbo.",
        ".....odbbbblbbbbbbbbbbbbbbbbbbbbbbo.",
        ".....odbbblllbbbbbbbbbbbbbbbbbbbbbo.",
        ".....odbblllllbllbbbbkkbbbbbbkkbbbo.",
        ".oo..odbbllllllllbbbkbbklpllkbbkbbo.",
        "ozyooodbbblllllllbbqbbbllllllbbbqdo.",
        "ozyyyybbbbbbbbbbbbbbbbbllllllbbbdo..",
        ".ozzzzddbbbbbbbbbbbbbbbbllllbbbdo...",
        "..ooooooddbbbbbbbbbbddbbbbbbbbdo....",
        "........ooddddddddddooddddddddo.....",
        "..........oooooooooo..oooooooo......",
        "...................................."
    ],
    "roll3": [
        "....................................",
        "....................................",
        "....................................",
        "....................................",
        "....................................",
        "...................oo..........oo...",
        "..................odxoooooooooodxo..",
        ".................oodxxxxxxxxxxxxxo..",
        "......ooo....oooozypxxxxxxxxxxxpxo..",
        ".....opppoooopppyyypxxxxxxxxxxxpxo..",
        ".....odbbbyybbbbbybbbxxxxxxxxxxbbo..",
        ".....odbbbbbbbbbbbbbbbbbxxxxbbbbbbo.",
        ".....odbbbbbbbbbbbbbbbbbbbbbbbbbbbo.",
        ".....odbbbblbbbbbbbbbbbbbbbbbbbbbbo.",
        ".....odbbblllbbbbbbbbbbbbbbbbbbbbbo.",
        ".....odbblllllbllbbbbkkbbbbbbkkbbbo.",
        ".....odbbllllllllbbbkbbklpllkbbkbbo.",
        ".....odbbblllllllbbqbbbllllllbbbqdo.",
        ".o..oodbbbbbbbbbbbbbbbbllllllbbbdo..",
        "ozoozybdbbbbbbbbbbbbbbbbllllbbbdo...",
        "zyzzzzzoddbbbbbbbbbbddbbbbbbbbdo....",
        "ozooooo.ooddddddddddooddddddddo.....",
        ".o........oooooooooo..oooooooo......",
        "...................................."
    ]
]

let HEART = [
    ".oo.oo.",
    "orrorro",
    "orwrrro",
    "orrrrro",
    ".orrro.",
    "..oro..",
    "...o..."
]

struct Coat {
    let key: String
    let name: String
    let o: String, b: String, l: String, x: String, y: String, p: String, e: String
}

let COATS: [Coat] = [
    Coat(key: "white", name: "흰둥이", o: "#4a3c3c", b: "#ffffff", l: "#ffffff", x: "#ffffff", y: "#f0eded", p: "#f4a6b4", e: "#4b9be0"),
    Coat(key: "black", name: "까망", o: "#0c0c0c", b: "#262626", l: "#262626", x: "#262626", y: "#262626", p: "#d98aa0", e: "#e8c33c"),
    Coat(key: "calico", name: "삼색이", o: "#3a2a22", b: "#ffffff", l: "#ffffff", x: "#f0a050", y: "#4a3c36", p: "#f4a6b4", e: "#6c8f3a"),
    Coat(key: "gray", name: "회색", o: "#33383b", b: "#9da4a8", l: "#bfc4c7", x: "#8a9196", y: "#8a9196", p: "#f0a6b2", e: "#3f9e7f"),
    Coat(key: "cheese", name: "치즈", o: "#4a2c1a", b: "#f6b955", l: "#fde3a7", x: "#e8973a", y: "#e8973a", p: "#f2a0a8", e: "#4f8a3a"),
    Coat(key: "pink", name: "딸기우유", o: "#6a3c46", b: "#f9d7de", l: "#fdebef", x: "#f4c2cd", y: "#f4c2cd", p: "#f08aa0", e: "#6aa6e8")
]

func coatFor(_ key: String) -> Coat { COATS.first { $0.key == key } ?? COATS[0] }

extension Color {
    init(hex: String) {
        let s = hex.hasPrefix("#") ? String(hex.dropFirst()) : hex
        let v = UInt32(s, radix: 16) ?? 0
        self.init(red: Double((v >> 16) & 0xff) / 255, green: Double((v >> 8) & 0xff) / 255, blue: Double(v & 0xff) / 255)
    }
}

func mixHex(_ a: String, _ b: String, _ t: Double) -> Color {
    func rgb(_ h: String) -> (Double, Double, Double) {
        let s = h.hasPrefix("#") ? String(h.dropFirst()) : h
        let v = UInt32(s, radix: 16) ?? 0
        return (Double((v >> 16) & 0xff), Double((v >> 8) & 0xff), Double(v & 0xff))
    }
    let x = rgb(a), y = rgb(b)
    return Color(red: (x.0 * (1 - t) + y.0 * t) / 255, green: (x.1 * (1 - t) + y.1 * t) / 255, blue: (x.2 * (1 - t) + y.2 * t) / 255)
}

func isDark(_ hex: String) -> Bool {
    let s = hex.hasPrefix("#") ? String(hex.dropFirst()) : hex
    let v = UInt32(s, radix: 16) ?? 0
    let r = Double((v >> 16) & 0xff), g = Double((v >> 8) & 0xff), b = Double(v & 0xff)
    return (0.299 * r + 0.587 * g + 0.114 * b) < 80
}

struct PixelSprite: View {
    var rows: [String]
    var coat: Coat
    var blink: Bool = false
    var flip: Bool = false
    var px: CGFloat = 4

    func isEye(_ ch: Character) -> Bool { ch == "e" || ch == "f" || ch == "h" }

    func color(_ ch: Character, row: Int, col: Int) -> Color? {
        if blink && isEye(ch) {
            // 눈 감기: 눈의 맨 아래 줄은 선, 나머지는 털색
            let below: Character = row + 1 < rows.count ? Array(rows[row + 1])[col] : "."
            return isEye(below) ? Color(hex: coat.b) : Color(hex: coat.o)
        }
        switch ch {
        case "o": return Color(hex: coat.o)
        case "b": return Color(hex: coat.b)
        case "l": return Color(hex: coat.l)
        case "x": return Color(hex: coat.x)
        case "y": return Color(hex: coat.y)
        case "p": return Color(hex: coat.p)
        case "d": return coat.b.lowercased() == "#ffffff" ? Color(hex: "#e4dede")
                         : mixHex(coat.b, "#000000", isDark(coat.b) ? 0.35 : 0.10)
        case "z": return mixHex(coat.y, "#000000", 0.14)
        case "e": return Color(hex: coat.e)
        case "f": return mixHex(coat.e, "#ffffff", 0.45)
        case "h": return Color.white
        case "k": return Color(hex: isDark(coat.b) ? coat.e : coat.o)
        case "q": return isDark(coat.b) ? Color(hex: coat.b) : Color(hex: "#f7a8b8")
        default: return nil
        }
    }

    var body: some View {
        let w = rows.first?.count ?? 0
        Canvas { ctx, _ in
            for (r, line) in rows.enumerated() {
                for (c, ch) in line.enumerated() {
                    guard let col = color(ch, row: r, col: c) else { continue }
                    let x = flip ? CGFloat(w - 1 - c) : CGFloat(c)
                    ctx.fill(Path(CGRect(x: x * px, y: CGFloat(r) * px, width: px, height: px)), with: .color(col))
                }
            }
        }
        .frame(width: CGFloat(w) * px, height: CGFloat(rows.count) * px)
    }
}

struct PixelHeart: View {
    var px: CGFloat = 3
    var body: some View {
        Canvas { ctx, _ in
            for (r, line) in HEART.enumerated() {
                for (c, ch) in line.enumerated() {
                    let col: Color
                    switch ch {
                    case "o": col = Color(hex: "#3a1a20")
                    case "r": col = Color(hex: "#ec5b78")
                    case "w": col = Color.white
                    default: continue
                    }
                    ctx.fill(Path(CGRect(x: CGFloat(c) * px, y: CGFloat(r) * px, width: px, height: px)), with: .color(col))
                }
            }
        }
        .frame(width: 7 * px, height: 7 * px)
    }
}

// MARK: - 픽셀 글꼴 · 말풍선 · 버튼

func registerFonts() {
    for name in ["Galmuri11.ttf", "Galmuri11-Bold.ttf"] {
        let url = Store.dir.appendingPathComponent(name)
        if FileManager.default.fileExists(atPath: url.path) {
            CTFontManagerRegisterFontsForURL(url as CFURL, .process, nil)
        }
    }
}

func pixelFont(_ size: CGFloat, bold: Bool = false) -> Font {
    let name = bold ? "Galmuri11-Bold" : "Galmuri11"
    if NSFont(name: name, size: size) != nil { return .custom(name, size: size) }
    return .system(size: size, weight: bold ? .bold : .regular, design: .monospaced)
}

let INK = Color(hex: "#1b1b1b")
let PAPER = Color.white
let SHADE = Color(hex: "#b9b9b9")

/// 픽셀 말풍선 배경: 계단식 모서리 + 위쪽 꼬리(고양이를 가리킴) + 오른쪽 아래 그림자
struct PixelBubbleBG: View {
    var p: CGFloat = 3
    var tailFromRight: Int = 12 // 꼬리가 오른쪽에서 몇 칸 떨어져 있는지

    var body: some View {
        Canvas { ctx, size in
            let n = Int((size.width - p) / p)          // 가로 칸
            let m = Int((size.height - p) / p) - 3     // 몸통 세로 칸 (위쪽 꼬리 3칸 제외)
            guard n > 6, m > 4 else { return }
            let tc = max(3, n - tailFromRight)
            func inside(_ x: Int, _ y: Int) -> Bool {
                if x < 0 || y < 0 || x >= n { return false }
                if y < 3 { // 꼬리: 위로 갈수록 좁아짐
                    switch y {
                    case 0: return x >= tc + 2 && x <= tc + 3
                    case 1: return x >= tc + 1 && x <= tc + 3
                    default: return x >= tc && x <= tc + 3
                    }
                }
                let by = y - 3
                if by >= m { return false }
                let cx = min(x, n - 1 - x), cy = min(by, m - 1 - by)
                if (cx == 0 && cy <= 1) || (cx == 1 && cy == 0) { return false }
                return true
            }
            for y in 0..<(m + 4) {
                for x in 0..<(n + 1) {
                    let r = CGRect(x: CGFloat(x) * p, y: CGFloat(y) * p, width: p, height: p)
                    if inside(x, y) {
                        let edge = !inside(x - 1, y) || !inside(x + 1, y) || !inside(x, y - 1) || !inside(x, y + 1)
                        ctx.fill(Path(r), with: .color(edge ? INK : PAPER))
                    } else if inside(x - 1, y - 1) {
                        ctx.fill(Path(r), with: .color(SHADE))
                    }
                }
            }
        }
    }
}

struct PixelButtonStyle: ButtonStyle {
    var primary = false
    var tint: Color? = nil
    func makeBody(configuration: Configuration) -> some View {
        let down = configuration.isPressed
        return configuration.label
            .font(pixelFont(12))
            .foregroundColor(primary || tint != nil ? PAPER : INK)
            .padding(.horizontal, 6)
            .padding(.vertical, 4)
            .background(Rectangle().fill(tint ?? (primary ? INK : PAPER)))
            .overlay(Rectangle().stroke(INK, lineWidth: 2))
            .background(Rectangle().fill(SHADE).offset(x: down ? 0 : 3, y: down ? 0 : 3))
            .offset(x: down ? 3 : 0, y: down ? 3 : 0)
    }
}

// MARK: - 고양이 연출

enum Pose { case sit, wave, hop, roll }
enum BubbleMode: Equatable { case none, alert, info, lunch, message(String) }
enum Phase { case hidden, entering, staying, strolling, farewell, leaving }

final class Director: ObservableObject {
    @Published var pose: Pose = .sit
    @Published var frameName = "sit"
    @Published var facingRight = false
    @Published var blink = false
    @Published var lift: CGFloat = 0       // 점프 높이
    @Published var heartBob: CGFloat = 0
    @Published var bubble: BubbleMode = .none

    var phase: Phase = .hidden
    var x: CGFloat = 0            // 고양이 상자의 오른쪽 끝 (화면 좌표)
    var homeX: CGFloat = 0
    var strollTo: CGFloat = 0
    var afterArrive: BubbleMode = .none
    var clock: Double = 0
    var poseClock: Double = 0
    var nextIdle = Date()
    var poseUntil = Date.distantFuture
    var farewellUntil = Date()
    var nextBlink = Date().addingTimeInterval(3)
    let hopSpeed: CGFloat = 120

    var onMove: (() -> Void)?
    var onShow: (() -> Void)?
    var onHide: (() -> Void)?
    static let px: CGFloat = 4
    static let boxW: CGFloat = 36 * px + 8
    static let headroom: CGFloat = 30

    var screen: NSRect { NSScreen.screens.first?.visibleFrame ?? NSRect(x: 0, y: 0, width: 1440, height: 900) }

    func setPose(_ p: Pose) { pose = p; poseClock = 0 }

    func summon(_ mode: BubbleMode) {
        switch phase {
        case .hidden, .leaving, .farewell:
            if phase == .hidden { x = screen.maxX + Director.boxW + 10 }
            homeX = screen.maxX - 12
            phase = .entering
            setPose(.hop)
            facingRight = false
            bubble = .none
            afterArrive = mode
            onShow?()
        case .entering:
            afterArrive = mode
        case .staying, .strolling:
            if bubble != .alert || mode == .alert { bubble = mode }
            if pose == .roll { setPose(.sit) }
        }
    }

    func dismiss(_ message: String?) {
        guard phase != .hidden else { return }
        if let m = message {
            bubble = .message(m)
            setPose(.wave)
            poseUntil = Date().addingTimeInterval(1.8)
            phase = .farewell
            farewellUntil = Date().addingTimeInterval(1.8)
        } else {
            startLeaving()
        }
    }

    func startLeaving() {
        bubble = .none
        phase = .leaving
        setPose(.hop)
        facingRight = true
    }

    func poke() {
        guard phase == .staying else { return }
        if pose == .roll { setPose(.sit) } else { setPose(.roll); poseUntil = Date().addingTimeInterval(4) }
        nextIdle = Date().addingTimeInterval(4)
    }

    // 웅크림 → 도약 → 공중 → 착지 (참고 영상처럼 통통 튀며 이동)
    func hopFrame() -> (String, CGFloat) {
        let cycle = 0.56
        let t = poseClock.truncatingRemainder(dividingBy: cycle) / cycle
        switch t {
        case ..<0.18: return ("crouch", 0)
        case ..<0.40: return ("leap", CGFloat(sin((t - 0.18) / 0.62 * .pi)) * 16)
        case ..<0.72: return ("air", CGFloat(sin((t - 0.18) / 0.62 * .pi)) * 16)
        default: return ("land", CGFloat(max(0, sin((t - 0.18) / 0.62 * .pi))) * 16)
        }
    }

    func tick(_ dt: Double) {
        clock += dt
        poseClock += dt
        let now = Date()

        // 그림 고르기
        var name = "sit"
        var l: CGFloat = 0
        switch pose {
        case .sit: name = "sit"
        case .wave: name = Int(poseClock / 0.28) % 2 == 0 ? "wave" : "sit"
        case .hop: (name, l) = hopFrame()
        case .roll: name = ["roll1", "roll2", "roll3", "roll2"][Int(poseClock / 0.2) % 4]
        }
        if name != frameName { frameName = name }
        if abs(l - lift) > 0.5 { lift = l }
        if pose == .roll {
            let hb = CGFloat((sin(clock * 3) * 3).rounded())
            if hb != heartBob { heartBob = hb }
        }
        if now >= nextBlink {
            blink = true
            nextBlink = now.addingTimeInterval(Double.random(in: 2.5...5))
            DispatchQueue.main.asyncAfter(deadline: .now() + 0.14) { [weak self] in self?.blink = false }
        }

        switch phase {
        case .hidden:
            return
        case .entering:
            x -= hopSpeed * CGFloat(dt)
            if x <= homeX {
                x = homeX
                phase = .staying
                bubble = afterArrive
                setPose(.wave)                       // 도착 인사
                poseUntil = now.addingTimeInterval(1.7)
                nextIdle = now.addingTimeInterval(Double.random(in: 5...8))
            }
        case .staying:
            if now >= poseUntil {
                setPose(.sit)
                poseUntil = .distantFuture
            }
            if now >= nextIdle {
                let r = Double.random(in: 0..<1)
                if r < 0.5 {
                    setPose(.roll)                   // 배 까고 뒹굴뒹굴
                    poseUntil = now.addingTimeInterval(Double.random(in: 3.5...5.5))
                } else if r < 0.75 {
                    setPose(.wave)
                    poseUntil = now.addingTimeInterval(1.4)
                } else {
                    strollTo = homeX - CGFloat.random(in: 50...110)
                    facingRight = false
                    setPose(.hop)
                    phase = .strolling
                }
                nextIdle = now.addingTimeInterval(Double.random(in: 7...11))
            }
        case .strolling:
            let dir: CGFloat = strollTo < x ? -1 : 1
            x += dir * hopSpeed * 0.7 * CGFloat(dt)
            facingRight = dir > 0
            if (dir < 0 && x <= strollTo) || (dir > 0 && x >= strollTo) {
                x = strollTo
                if abs(strollTo - homeX) > 1 {
                    strollTo = homeX
                } else {
                    phase = .staying
                    facingRight = false
                    setPose(.sit)
                    poseUntil = .distantFuture
                }
            }
        case .farewell:
            if now >= farewellUntil { startLeaving() }
        case .leaving:
            x += hopSpeed * 1.2 * CGFloat(dt)
            if x > screen.maxX + Director.boxW + 20 {
                phase = .hidden
                bubble = .none
                onHide?()
                return
            }
        }
        onMove?()
    }
}

// MARK: - 말풍선 내용

struct BubbleView: View {
    @ObservedObject var store: Store
    @ObservedObject var dir: Director
    var onSettings: () -> Void

    func row(_ r: Reminder) -> some View {
        VStack(alignment: .leading, spacing: 2) {
            HStack(alignment: .firstTextBaseline, spacing: 6) {
                Text("▸").font(pixelFont(12))
                Text(r.name).font(pixelFont(12, bold: true))
                if let d = r.due, !d.isEmpty {
                    Text("~\(d)").font(pixelFont(12)).foregroundColor(Color(hex: "#6a6a6a"))
                }
            }
            if let n = r.note, !n.isEmpty {
                Text("  \(n)").font(pixelFont(12)).foregroundColor(Color(hex: "#6a6a6a"))
            }
        }
    }

    var content: some View {
        VStack(alignment: .leading, spacing: 8) {
            switch dir.bubble {
            case .alert:
                Text(store.testMode ? "[테스트] 보고할 시간이다냥!" : "보고할 시간이다냥!").font(pixelFont(12, bold: true))
                ForEach(store.todayDue) { r in row(r) }
                HStack(spacing: 8) {
                    if store.snoozeCount < store.config.max_snooze {
                        Button("\(store.config.snooze_minutes)분 뒤에") {
                            store.snooze()
                            dir.dismiss("\(store.config.snooze_minutes)분 뒤에 다시 올게냥")
                        }.buttonStyle(PixelButtonStyle())
                    }
                    if store.todayDue.contains(where: { !($0.link ?? "").isEmpty }) {
                        Button("보고하러 가기") { store.openLinks() }.buttonStyle(PixelButtonStyle())
                    }
                    Button("완료") {
                        store.done()
                        dir.dismiss(cheer())
                    }.buttonStyle(PixelButtonStyle(primary: true))
                }
                .padding(.top, 2)
            case .info:
                Text("오늘 \(dateLabel(Date()))").font(pixelFont(12, bold: true))
                if store.todayDue.isEmpty {
                    Text("오늘은 보고 없다냥").font(pixelFont(12))
                } else {
                    ForEach(store.todayDue) { r in row(r) }
                    Text(store.doneToday ? "✓ 오늘 보고 끝!" : "\(store.config.notify_at)에 다시 올게냥")
                        .font(pixelFont(12)).foregroundColor(Color(hex: "#6a6a6a"))
                }
                HStack(spacing: 8) {
                    Button("설정") { onSettings() }.buttonStyle(PixelButtonStyle())
                    Spacer()
                    Button("들어가") { dir.dismiss(cheer()) }.buttonStyle(PixelButtonStyle(primary: true))
                }
                .padding(.top, 2)
            case .lunch:
                Text("오늘 점심 뭐 먹냥?").font(pixelFont(12, bold: true))
                Text("회사 근처 700m 맛집 \(LUNCH_PLACES.count)곳 중 2곳 랜덤")
                    .font(pixelFont(11)).foregroundColor(Color(hex: "#6a6a6a"))
                ForEach(store.lunchPicks) { p in
                    HStack(alignment: .center, spacing: 8) {
                        VStack(alignment: .leading, spacing: 2) {
                            Text("· \(p.name)").font(pixelFont(12, bold: true))
                            Text("\(p.category) · 도보 \(p.walk)분 · 약 \(p.meters)m")
                                .font(pixelFont(11)).foregroundColor(Color(hex: "#6a6a6a"))
                        }
                        Spacer(minLength: 4)
                        Button("N지도") { if let u = p.naverURL { NSWorkspace.shared.open(u) } }
                            .buttonStyle(PixelButtonStyle(tint: Color(hex: "#03c75a")))
                    }
                }
                HStack(spacing: 8) {
                    Button("다시 추천") { store.rollLunch() }.buttonStyle(PixelButtonStyle())
                    Spacer()
                    Button("들어가") { dir.dismiss(cheer()) }.buttonStyle(PixelButtonStyle(primary: true))
                }
                .padding(.top, 2)
            case .message(let m):
                Text(m).font(pixelFont(12, bold: true))
            case .none:
                EmptyView()
            }
        }
        .foregroundColor(INK)
    }

    var body: some View {
        content
            .padding(.horizontal, 15)
            .padding(.vertical, 13)
            .padding(.top, 9)             // 꼬리 자리
            .padding([.trailing, .bottom], 3) // 그림자 자리
            .frame(width: 280, alignment: .leading)
            .background(PixelBubbleBG(p: 3, tailFromRight: 24))
            .environment(\.colorScheme, .light)
    }
}

// MARK: - 펫 화면

struct PetView: View {
    @ObservedObject var store: Store
    @ObservedObject var dir: Director
    var onSettings: () -> Void

    var body: some View {
        let rows = SPRITES[dir.frameName] ?? SPRITES["sit"]!
        VStack(alignment: .trailing, spacing: 0) {
            ZStack(alignment: .bottom) {
                PixelSprite(rows: rows, coat: coatFor(store.config.cat),
                            blink: dir.blink, flip: dir.facingRight, px: Director.px)
                    .offset(y: -dir.lift)
                if dir.pose == .roll {
                    PixelHeart(px: 3)
                        .offset(x: 30, y: -(CGFloat(rows.count) * Director.px) - 2 + dir.heartBob)
                }
            }
            .frame(width: Director.boxW, height: 31 * Director.px + Director.headroom, alignment: .bottom)
            .contentShape(Rectangle())
            .onTapGesture {
                if dir.bubble == .none { dir.bubble = .info } else { dir.poke() }
            }
            .contextMenu {
                Button("오늘 보고 보기") { dir.summon(.info) }
                Button("점심 추천") { store.rollLunch(); dir.summon(.lunch) }
                Button("설정 열기") { onSettings() }
                Button("알림 테스트") { store.test() }
                Button("들어가 있기") { dir.dismiss(cheer()) }
            }
            if dir.bubble != .none {
                BubbleView(store: store, dir: dir, onSettings: onSettings)
                    .padding(.trailing, 14)
                    .padding(.top, -6)
            }
        }
        .fixedSize()
    }
}

// MARK: - 설정 창

struct ReminderEditor: View {
    @Binding var r: Reminder
    var others: [String]
    var onDelete: () -> Void

    func label(_ s: String) -> some View {
        Text(s).foregroundColor(.secondary).frame(width: 64, alignment: .leading)
    }

    func opt(_ kp: WritableKeyPath<Reminder, String?>) -> Binding<String> {
        Binding(get: { r[keyPath: kp] ?? "" },
                set: { r[keyPath: kp] = $0.isEmpty ? nil : $0 })
    }

    var typeBinding: Binding<String> {
        Binding(get: { r.type }, set: { t in
            r.type = t
            if t == "monthly" && r.week == nil && r.day == nil { r.week = "last"; if r.weekday == nil { r.weekday = "fri" } }
            if t == "weekly" && r.weekday == nil { r.weekday = "fri" }
        })
    }

    func dayBinding(_ k: String) -> Binding<Bool> {
        let def = ["mon", "tue", "wed", "thu", "fri"]
        return Binding(get: { (r.days ?? def).contains(k) }, set: { on in
            var d = r.days ?? def
            if on { if !d.contains(k) { d.append(k) } } else { d.removeAll { $0 == k } }
            r.days = WD_KEYS.filter { d.contains($0) }
        })
    }

    var weekdayPicker: some View {
        Picker("", selection: Binding(get: { r.weekday ?? "fri" }, set: { r.weekday = $0 })) {
            ForEach(WD_KEYS, id: \.self) { k in Text("\(WD_KO[k] ?? k)요일").tag(k) }
        }
        .labelsHidden()
        .frame(width: 96)
    }

    var monthlyMode: Binding<String> {
        Binding(get: {
            if r.week == "last" { return "lastweek" }
            if r.day == "last" { return "lastday" }
            return "day"
        }, set: { m in
            switch m {
            case "lastweek": r.week = "last"; r.day = nil; if r.weekday == nil { r.weekday = "fri" }
            case "lastday": r.week = nil; r.day = "last"
            default: r.week = nil; r.day = "1"
            }
        })
    }

    // 생략 조건: 여러 개 선택
    func skipBinding(_ name: String) -> Binding<Bool> {
        Binding(get: { (r.skip_if_due ?? []).contains(name) }, set: { on in
            var list = r.skip_if_due ?? []
            if on { if !list.contains(name) { list.append(name) } } else { list.removeAll { $0 == name } }
            r.skip_if_due = list.isEmpty ? nil : list
        })
    }

    var skipLabel: String {
        let list = r.skip_if_due ?? []
        return list.isEmpty ? "없음" : list.joined(separator: ", ")
    }

    var dayNum: Binding<Int> {
        Binding(get: { Int(r.day ?? "") ?? 1 }, set: { r.day = String($0) })
    }

    var body: some View {
        GroupBox {
            VStack(alignment: .leading, spacing: 9) {
                HStack {
                    TextField("보고 이름", text: $r.name).font(.system(size: 14, weight: .semibold))
                    Button(action: onDelete) { Image(systemName: "trash") }
                        .buttonStyle(.borderless)
                        .help("이 보고 삭제")
                }
                HStack {
                    label("주기")
                    Picker("", selection: typeBinding) {
                        Text("매일").tag("daily")
                        Text("매주").tag("weekly")
                        Text("매월").tag("monthly")
                    }
                    .pickerStyle(.segmented)
                    .labelsHidden()
                    .frame(width: 200)
                }
                if r.type == "daily" {
                    HStack(spacing: 8) {
                        label("요일")
                        ForEach(WD_KEYS, id: \.self) { k in
                            Toggle(WD_KO[k] ?? k, isOn: dayBinding(k)).toggleStyle(.checkbox)
                        }
                    }
                }
                if r.type == "weekly" {
                    HStack { label("요일"); weekdayPicker }
                }
                if r.type == "monthly" {
                    HStack {
                        label("언제")
                        Picker("", selection: monthlyMode) {
                            Text("마지막 주").tag("lastweek")
                            Text("말일").tag("lastday")
                            Text("날짜 지정").tag("day")
                        }
                        .labelsHidden()
                        .frame(width: 110)
                        if r.week == "last" { weekdayPicker }
                        if r.week != "last" && r.day != "last" {
                            Stepper("\(dayNum.wrappedValue)일", value: dayNum, in: 1...31)
                        }
                    }
                }
                HStack {
                    label("마감")
                    TextField("17:00", text: opt(\.due)).frame(width: 64)
                    Text("공휴일이면").foregroundColor(.secondary).padding(.leading, 10)
                    Picker("", selection: Binding(get: { r.on_holiday ?? "skip" }, set: { r.on_holiday = $0 })) {
                        Text("건너뛰기").tag("skip")
                        Text("전 영업일로 당기기").tag("previous_workday")
                    }
                    .labelsHidden()
                    .frame(width: 150)
                }
                HStack { label("링크"); TextField("https://", text: opt(\.link)) }
                HStack { label("메모"); TextField("예: 실적 시트 첨부", text: opt(\.note)) }
                HStack {
                    label("생략")
                    Menu {
                        if others.isEmpty { Text("다른 보고가 없어요") }
                        ForEach(others, id: \.self) { n in
                            Toggle(n, isOn: skipBinding(n))
                        }
                        if !(r.skip_if_due ?? []).isEmpty {
                            Divider()
                            Button("모두 해제") { r.skip_if_due = nil }
                        }
                    } label: {
                        Text(skipLabel)
                    }
                    .fixedSize()
                    Text("이 보고가 있는 날엔 생략 (여러 개 선택 가능)")
                        .font(.caption)
                        .foregroundColor(.secondary)
                }
            }
            .padding(6)
        }
    }
}

struct SettingsView: View {
    @ObservedObject var store: Store
    @State private var draft: Config
    @State private var holidaysText: String
    @State private var savedAt: Date? = nil

    init(store: Store) {
        _store = ObservedObject(wrappedValue: store)
        _draft = State(initialValue: store.config)
        _holidaysText = State(initialValue: store.config.holidays.joined(separator: "\n"))
    }

    var preview: Config {
        var c = draft
        c.holidays = parseHolidays(holidaysText)
        return c
    }

    func binding(_ id: UUID) -> Binding<Reminder> {
        Binding(get: { draft.reminders.first { $0.id == id } ?? Reminder() },
                set: { nv in
                    if let i = draft.reminders.firstIndex(where: { $0.id == id }) { draft.reminders[i] = nv }
                })
    }

    func save() {
        draft.holidays = parseHolidays(holidaysText)
        store.save(draft)
        savedAt = Date()
    }

    var body: some View {
        HStack(spacing: 0) {
            VStack(spacing: 0) {
                ScrollView {
                    VStack(alignment: .leading, spacing: 14) {
                        GroupBox(label: Text("알림").font(.headline)) {
                            HStack(spacing: 10) {
                                Text("알림 시각").foregroundColor(.secondary)
                                TextField("16:50", text: $draft.notify_at).frame(width: 64)
                                Text("다시 알림").foregroundColor(.secondary).padding(.leading, 8)
                                Stepper("\(draft.snooze_minutes)분 뒤", value: $draft.snooze_minutes, in: 1...120)
                                Text("최대").foregroundColor(.secondary).padding(.leading, 8)
                                Stepper("\(draft.max_snooze)번", value: $draft.max_snooze, in: 0...20)
                                Spacer()
                            }
                            .padding(6)
                        }

                        GroupBox(label: Text("점심 추천").font(.headline)) {
                            HStack(spacing: 10) {
                                Toggle("평일마다 점심 추천 받기", isOn: $draft.lunch_enabled)
                                Text("시각").foregroundColor(.secondary).padding(.leading, 8)
                                TextField("11:40", text: $draft.lunch_time).frame(width: 64)
                                Spacer()
                            }
                            .padding(6)
                        }

                        GroupBox(label: Text("고양이").font(.headline)) {
                            LazyVGrid(columns: [GridItem(.adaptive(minimum: 74), spacing: 8)], spacing: 8) {
                                ForEach(COATS, id: \.key) { c in
                                    Button(action: { draft.cat = c.key }) {
                                        VStack(spacing: 4) {
                                            PixelSprite(rows: SPRITES["sit"]!, coat: c, px: 2.6)
                                            Text(c.name).font(.system(size: 11))
                                        }
                                        .padding(6)
                                        .frame(maxWidth: .infinity)
                                        .background(RoundedRectangle(cornerRadius: 8)
                                            .fill(draft.cat == c.key ? Color.accentColor.opacity(0.18) : Color.clear))
                                        .overlay(RoundedRectangle(cornerRadius: 8)
                                            .stroke(draft.cat == c.key ? Color.accentColor : Color.gray.opacity(0.25),
                                                    lineWidth: draft.cat == c.key ? 2 : 1))
                                    }
                                    .buttonStyle(.plain)
                                }
                            }
                            .padding(6)
                        }

                        Text("보고 목록").font(.headline)
                        ForEach(draft.reminders) { item in
                            ReminderEditor(
                                r: binding(item.id),
                                others: draft.reminders.filter { $0.id != item.id }.map { $0.name },
                                onDelete: {
                                    let id = item.id
                                    DispatchQueue.main.async { draft.reminders.removeAll { $0.id == id } }
                                })
                        }
                        Button("+ 보고 추가") {
                            var r = Reminder()
                            r.days = ["mon", "tue", "wed", "thu", "fri"]
                            r.due = "17:00"
                            draft.reminders.append(r)
                        }

                        GroupBox(label: Text("쉬는 날 (한 줄에 하나, 2027-01-01 형식)").font(.headline)) {
                            TextEditor(text: $holidaysText)
                                .font(.system(.body, design: .monospaced))
                                .frame(height: 130)
                        }
                    }
                    .padding(18)
                }
                Divider()
                HStack {
                    if let s = savedAt {
                        Text("저장됨 \(DateFormatter.localizedString(from: s, dateStyle: .none, timeStyle: .short))")
                            .foregroundColor(.secondary)
                    }
                    Spacer()
                    Button("되돌리기") {
                        draft = store.config
                        holidaysText = store.config.holidays.joined(separator: "\n")
                    }
                    Button("저장") { save() }.keyboardShortcut("s", modifiers: .command)
                }
                .padding(12)
            }
            .frame(minWidth: 560)

            Divider()

            VStack(alignment: .leading, spacing: 10) {
                Text("미리보기 · 앞으로 4주").font(.headline)
                Text("고치는 대로 바로 바뀌어요. 저장해야 펫에 적용돼요.")
                    .font(.caption).foregroundColor(.secondary)
                ScrollView {
                    VStack(alignment: .leading, spacing: 8) {
                        ForEach(upcomingList(preview, from: 0, to: 27)) { u in
                            VStack(alignment: .leading, spacing: 3) {
                                Text(dateLabel(u.date) + (ymd(u.date) == ymd(Date()) ? " · 오늘" : ""))
                                    .font(.system(size: 12, weight: .semibold))
                                    .foregroundColor(wdOf(u.date) == 6 ? Color.orange : Color.primary)
                                ForEach(u.items) { r in
                                    Text(r.name).font(.system(size: 12)).foregroundColor(.secondary)
                                }
                            }
                            Divider()
                        }
                    }
                }
            }
            .padding(16)
            .frame(width: 250)
        }
        .frame(minWidth: 820, minHeight: 600)
    }
}

// MARK: - 앱

final class PetPanel: NSPanel {
    override var canBecomeKey: Bool { true }
}

final class AppDelegate: NSObject, NSApplicationDelegate {
    let store = Store()
    let dir = Director()
    var panel: PetPanel!
    var settingsWindow: NSWindow?
    var timer: Timer?
    var animTimer: Timer?
    var subs = Set<AnyCancellable>()
    var statusItem: NSStatusItem!
    var updateTimer: Timer?
    var updating = false

    func applicationDidFinishLaunching(_ notification: Notification) {
        registerFonts()
        setupEditMenu()

        panel = PetPanel(contentRect: NSRect(x: 0, y: 0, width: 160, height: 100),
                         styleMask: [.borderless, .nonactivatingPanel],
                         backing: .buffered, defer: false)
        panel.isOpaque = false
        panel.backgroundColor = .clear
        panel.hasShadow = false
        panel.level = .floating
        panel.hidesOnDeactivate = false
        panel.collectionBehavior = [.canJoinAllSpaces, .fullScreenAuxiliary, .stationary]
        panel.contentView = NSHostingView(rootView: PetView(store: store, dir: dir,
                                                            onSettings: { [weak self] in self?.openSettings() }))

        dir.onMove = { [weak self] in self?.place() }
        dir.onShow = { [weak self] in self?.fit(); self?.panel.orderFrontRegardless() }
        dir.onHide = { [weak self] in self?.panel.orderOut(nil) }
        store.onLunch = { [weak self] in self?.dir.summon(.lunch) }
        store.onAlert = { [weak self] in
            NSSound(named: "Glass")?.play()
            self?.dir.summon(.alert)
        }
        dir.objectWillChange.sink { [weak self] _ in DispatchQueue.main.async { self?.fit() } }.store(in: &subs)
        store.objectWillChange.sink { [weak self] _ in DispatchQueue.main.async { self?.fit() } }.store(in: &subs)

        timer = Timer.scheduledTimer(withTimeInterval: 15, repeats: true) { [weak self] _ in self?.store.tick() }
        let t = Timer(timeInterval: 1.0 / 30.0, repeats: true) { [weak self] _ in self?.frameTick() }
        RunLoop.main.add(t, forMode: .common)
        animTimer = t

        setupStatusItem()
        store.tick()

        // 자동 업데이트: 켤 때 + 6시간마다 새 버전 확인
        DispatchQueue.main.asyncAfter(deadline: .now() + 20) { [weak self] in self?.checkForUpdate(manual: false) }
        updateTimer = Timer.scheduledTimer(withTimeInterval: 6 * 3600, repeats: true) { [weak self] _ in
            self?.checkForUpdate(manual: false)
        }
        if CommandLine.arguments.contains("--test") { store.test() }
    }

    var lastTick = Date()
    func frameTick() {
        let now = Date()
        dir.tick(min(now.timeIntervalSince(lastTick), 0.1))
        lastTick = now
    }

    func fit() {
        guard let v = panel.contentView else { return }
        let s = v.fittingSize
        if s != panel.frame.size { panel.setContentSize(s) }
        place()
    }

    func place() {
        // 화면 오른쪽 위 (메뉴 막대 바로 아래)
        panel.setFrameOrigin(NSPoint(x: dir.x - panel.frame.width, y: dir.screen.maxY - panel.frame.height))
    }

    // 메뉴 막대 아이콘: 고양이 얼굴 실루엣
    func menuIcon() -> NSImage {
        let rows = Array(SPRITES["sit"]!.prefix(11)).map { Array($0.prefix(16)) }
        let img = NSImage(size: NSSize(width: 16, height: 11), flipped: true) { _ in
            NSColor.black.setFill()
            for (r, line) in rows.enumerated() {
                for (c, ch) in line.enumerated() where ch != "." && ch != "e" && ch != "h" && ch != "p" {
                    NSRect(x: CGFloat(c), y: CGFloat(r), width: 1, height: 1).fill()
                }
            }
            return true
        }
        img.isTemplate = true
        return img
    }

    // 설정 창 입력칸에서 ⌘C·⌘V·⌘X·⌘A·⌘Z가 동작하도록 편집 메뉴를 만들어 둠
    func setupEditMenu() {
        let main = NSMenu()
        let appItem = NSMenuItem()
        let appMenu = NSMenu()
        appMenu.addItem(withTitle: "창 닫기", action: #selector(NSWindow.performClose(_:)), keyEquivalent: "w")
        appItem.submenu = appMenu
        main.addItem(appItem)

        let editItem = NSMenuItem()
        let edit = NSMenu(title: "편집")
        edit.addItem(withTitle: "실행 취소", action: Selector(("undo:")), keyEquivalent: "z")
        edit.addItem(withTitle: "다시 실행", action: Selector(("redo:")), keyEquivalent: "Z")
        edit.addItem(.separator())
        edit.addItem(withTitle: "오려두기", action: #selector(NSText.cut(_:)), keyEquivalent: "x")
        edit.addItem(withTitle: "복사하기", action: #selector(NSText.copy(_:)), keyEquivalent: "c")
        edit.addItem(withTitle: "붙여넣기", action: #selector(NSText.paste(_:)), keyEquivalent: "v")
        edit.addItem(withTitle: "모두 선택", action: #selector(NSText.selectAll(_:)), keyEquivalent: "a")
        editItem.submenu = edit
        main.addItem(editItem)
        NSApp.mainMenu = main
    }

    func setupStatusItem() {
        statusItem = NSStatusBar.system.statusItem(withLength: NSStatusItem.variableLength)
        statusItem.button?.image = menuIcon()
        statusItem.button?.toolTip = "보고냥"
        let menu = NSMenu()
        let ver = NSMenuItem(title: "보고냥 v\(APP_VERSION)", action: nil, keyEquivalent: "")
        ver.isEnabled = false
        menu.addItem(ver)
        menu.addItem(.separator())
        menu.addItem(menuItem("오늘 보고 보기", #selector(showInfo)))
        menu.addItem(menuItem("점심 추천", #selector(showLunch)))
        menu.addItem(menuItem("알림 테스트", #selector(testAlert)))
        menu.addItem(menuItem("설정…", #selector(settingsAction)))
        menu.addItem(menuItem("업데이트 하기", #selector(manualUpdate)))
        menu.addItem(.separator())
        menu.addItem(menuItem("보고냥 종료", #selector(quit)))
        statusItem.menu = menu
    }

    func menuItem(_ title: String, _ sel: Selector) -> NSMenuItem {
        let i = NSMenuItem(title: title, action: sel, keyEquivalent: "")
        i.target = self
        return i
    }

    @objc func showInfo() { dir.summon(.info) }
    @objc func showLunch() { store.rollLunch(); dir.summon(.lunch) }
    @objc func testAlert() { store.test() }
    @objc func settingsAction() { openSettings() }
    @objc func quit() { NSApp.terminate(nil) }
    @objc func manualUpdate() { checkForUpdate(manual: true) }

    // MARK: 자동 업데이트 (GitHub 최신 릴리스)

    func checkForUpdate(manual: Bool) {
        guard !APP_REPO.isEmpty, !updating,
              let url = URL(string: "https://github.com/\(APP_REPO)/releases/latest/download/version.txt") else {
            if manual { dir.summon(.message("업데이트 확인을 할 수 없다냥")) ; dismissLater() }
            return
        }
        var req = URLRequest(url: url)
        req.cachePolicy = .reloadIgnoringLocalCacheData
        URLSession.shared.dataTask(with: req) { [weak self] data, _, _ in
            let text = data.flatMap { String(data: $0, encoding: .utf8) }?
                .trimmingCharacters(in: .whitespacesAndNewlines) ?? ""
            DispatchQueue.main.async {
                guard let self = self else { return }
                if let remote = Int(text), let local = Int(APP_VERSION), remote > local {
                    self.runUpdate()
                } else if manual {
                    self.dir.summon(.message(text.isEmpty ? "인터넷 연결을 확인해 달라냥" : "최신 버전이다냥! (v\(APP_VERSION))"))
                    self.dismissLater()
                }
            }
        }.resume()
    }

    func dismissLater() {
        DispatchQueue.main.asyncAfter(deadline: .now() + 4) { [weak self] in
            guard let self = self, case .message = self.dir.bubble else { return }
            self.dir.dismiss(nil)
        }
    }

    func runUpdate() {
        updating = true
        let p = Process()
        p.executableURL = URL(fileURLWithPath: "/bin/bash")
        p.arguments = ["-c", "curl -fsSL https://github.com/\(APP_REPO)/releases/latest/download/install.sh | bash -s -- --update"]
        try? p.run()
    }

    func openSettings() {
        if settingsWindow == nil {
            let w = NSWindow(contentRect: NSRect(x: 0, y: 0, width: 860, height: 680),
                             styleMask: [.titled, .closable, .resizable, .miniaturizable],
                             backing: .buffered, defer: false)
            w.title = "보고냥 설정"
            w.isReleasedWhenClosed = false
            w.center()
            settingsWindow = w
        }
        settingsWindow?.contentView = NSHostingView(rootView: SettingsView(store: store))
        NSApp.activate(ignoringOtherApps: true)
        settingsWindow?.makeKeyAndOrderFront(nil)
    }
}

let app = NSApplication.shared
let delegate = AppDelegate()
app.delegate = delegate
app.setActivationPolicy(.accessory)
app.run()
