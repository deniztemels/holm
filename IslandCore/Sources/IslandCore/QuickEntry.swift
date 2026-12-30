import Foundation

/// What a typed line means: "25 min" is a timer, "tomorrow 14:00 dentist" is a reminder. Understands English and Turkish.
public struct QuickEntry: Equatable, Sendable {
    public enum Meaning: Equatable, Sendable {
        case timer(minutes: Int)
        case reminder(title: String, due: Date, hasTime: Bool)
        /// A timer has an end, and this one would be too far away.
        case tooLong
        /// Says when, but not what.
        case untitled
    }

    public private(set) var meaning: Meaning
    /// The words that say when. Everything else is the title.
    public private(set) var understood: [Range<String.Index>] = []

    /// Nothing for an empty line.
    public init?(_ text: String, now: Date, calendar: Calendar) {
        var reader = EntryReader(text, now: now, calendar: calendar)
        guard !reader.words.isEmpty else { return nil }
        if let minutes = reader.wholeDuration {
            meaning = CountdownTimer.allowedMinutes.contains(minutes) ? .timer(minutes: minutes) : .tooLong
            understood = reader.words.map(\.range)
            return
        }
        let (due, hasTime) = reader.readMoment()
        let title = reader.title
        meaning = title.isEmpty ? .untitled : .reminder(title: title, due: due, hasTime: hasTime)
        understood = reader.words.indices.filter(reader.used.contains).map { reader.words[$0].range }
    }
}

/// Goes through the words once for every kind of moment and marks the ones it could use.
private struct EntryReader {
    struct Word {
        var range: Range<String.Index>
        /// Without case, accents and the punctuation around it.
        var key: String
        /// In front of an apostrophe, which Turkish puts before an ending.
        var stem: String
        var ending: String?
    }

    enum Unit { case minutes(Int), days(Int) }
    enum DayPart { case morning, evening, night }
    struct Clock { var hour: Int, minute: Int, isExact: Bool }

    let text: String
    let words: [Word]
    private(set) var used: Set<Int> = []
    private let now: Date
    private let calendar: Calendar

    init(_ text: String, now: Date, calendar: Calendar) {
        self.text = text
        self.now = now
        self.calendar = calendar
        words = text.split(whereSeparator: \.isWhitespace).compactMap { part in
            let key = String(part).searchKey.replacing("’", with: "'").trimmingCharacters(in: CharacterSet(charactersIn: ".,;:!?()\"'"))
            let halves = key.split(separator: "'", maxSplits: 1).map(String.init)
            return Word(range: part.startIndex..<part.endIndex, key: key, stem: halves.first ?? "", ending: halves.count > 1 ? halves[1] : nil)
        }
    }

    private func key(_ index: Int) -> String { words.indices.contains(index) ? words[index].key : "" }
    private func stem(_ index: Int) -> String { words.indices.contains(index) ? words[index].stem : "" }

    // MARK: Lengths of time

    private static let units: [String: Unit] = {
        var units: [String: Unit] = [:]
        for name in ["dk", "dakika", "dakikalik", "min", "mins", "minute", "minutes"] { units[name] = .minutes(1) }
        for name in ["sa", "saat", "saatlik", "h", "hr", "hrs", "hour", "hours"] { units[name] = .minutes(60) }
        for name in ["gun", "day", "days"] { units[name] = .days(1) }
        for name in ["hafta", "week", "weeks"] { units[name] = .days(7) }
        return units
    }()

    /// "25 min", "25dk", "1.5 saat", "half an hour", "yarım saat".
    private func length(at index: Int) -> (unit: Unit, count: Int)? {
        if key(index) == "yarim", key(index + 1) == "saat" { return (.minutes(30), 2) }
        if key(index) == "half", key(index + 1) == "an", key(index + 2) == "hour" { return (.minutes(30), 3) }
        if ["a", "an", "bir"].contains(key(index)), let unit = Self.units[key(index + 1)] { return (unit, 2) }
        let word = key(index)
        let digits = word.prefix { $0.isASCII && ($0.isNumber || $0 == "." || $0 == ",") }
        guard let number = Double(digits.replacing(",", with: ".")), number > 0, number < 10_000 else { return nil }
        let rest = String(word.dropFirst(digits.count))
        guard let unit = Self.units[rest.isEmpty ? key(index + 1) : rest] else { return nil }
        let count = rest.isEmpty ? 2 : 1
        switch unit {
        case .minutes(let each): return (.minutes(Int((number * Double(each)).rounded())), count)
        case .days(let each): return number == number.rounded() ? (.days(Int(number) * each), count) : nil
        }
    }

    /// Several lengths in a row, such as "1 hour 20 min". Days and minutes do not mix.
    private func lengths(at start: Int) -> (unit: Unit, end: Int)? {
        guard var (total, count) = length(at: start) else { return nil }
        var index = start + count
        while case .minutes(let sum) = total {
            if ["and", "ve"].contains(key(index)), length(at: index + 1) != nil { index += 1 }
            guard case (.minutes(let more), let next)? = length(at: index) else { break }
            total = .minutes(sum + more)
            count = next
            index += count
        }
        return (total, index)
    }

    /// Only if the line says nothing else. "25 min walk" is something to remember.
    var wholeDuration: Int? {
        let extras: Set = ["timer", "sayac", "zamanlayici", "kur", "baslat", "start", "set"]
        let first = words.indices.first { !extras.contains(key($0)) } ?? words.endIndex
        guard case (.minutes(let minutes), let end)? = lengths(at: first), (end..<max(end, words.count)).allSatisfy({ extras.contains(key($0)) }) else { return nil }
        return minutes
    }

    // MARK: Moments

    mutating func readMoment() -> (due: Date, hasTime: Bool) {
        let today = calendar.startOfDay(for: now)
        if let minutes = readDelay() { return (startOfMinute(now + Double(minutes) * 60), true) }
        let part = readDayPart()
        let clock = readClock()
        // The hour has to be certain first, or "Friday at 3" looks as if it was over on a Friday morning.
        let hour = clock.map { self.hour(of: $0, in: part) } ?? 0
        let day = readDay(hasClock: clock.map { clock in
            // The night after a day reaches into the next one.
            (part == .night && hour < 6 ? hour + 24 : hour) * 60 + clock.minute
        })
        useWordsBesideMoment(hasClock: clock != nil)
        guard let clock else { return (day ?? today, false) }

        var due = moment(hour, clock.minute, on: day ?? today)
        if due <= now, day == nil || day == today {
            if !clock.isExact, part == nil, hour < 12, case let later = moment(hour + 12, clock.minute, on: today), later > now {
                due = later
            } else if day == nil || (part == .night && hour < 6) {
                due = moment(hour, clock.minute, on: adding(1, to: today))
            }
        }
        return (due, true)
    }

    /// On a clock with 24 hours.
    private func hour(of clock: Clock, in part: DayPart?) -> Int {
        let hour = clock.hour
        guard !clock.isExact else { return hour }
        return switch part {
        case .evening?: hour < 12 ? hour + 12 : hour
        case .night?: hour == 12 ? 0 : (6..<12).contains(hour) ? hour + 12 : hour
        case .morning?: hour
        // Nobody has a meeting at three at night.
        case nil: (1...6).contains(hour) ? hour + 12 : hour
        }
    }

    private func moment(_ hour: Int, _ minute: Int, on day: Date) -> Date {
        calendar.date(bySettingHour: hour, minute: minute, second: 0, of: day) ?? day
    }

    private func adding(_ days: Int, to day: Date) -> Date { calendar.date(byAdding: .day, value: days, to: day) ?? day }

    private func startOfMinute(_ date: Date) -> Date { calendar.dateInterval(of: .minute, for: date)?.start ?? date }

    /// "in 20 min", "20 dk sonra".
    private mutating func readDelay() -> Int? {
        for index in words.indices {
            guard let (range, unit) = delay(at: index), case .minutes(let minutes) = unit else { continue }
            used.formUnion(range)
            return minutes
        }
        return nil
    }

    private func delay(at index: Int) -> (Range<Int>, Unit)? {
        if key(index) == "in", let (unit, end) = lengths(at: index + 1) { return (index..<end, unit) }
        if let (unit, end) = lengths(at: index), ["sonra", "sonraya", "later"].contains(key(end)) { return (index..<end + 1, unit) }
        return nil
    }

    private static let parts: [String: DayPart] = [
        "sabah": .morning, "morning": .morning, "aksam": .evening, "aksama": .evening, "evening": .evening, "afternoon": .evening,
        "gece": .night, "night": .night, "tonight": .night
    ]

    private func readDayPart() -> DayPart? { words.indices.lazy.compactMap { Self.parts[stem($0)] }.first }

    private mutating func readClock() -> Clock? {
        for index in words.indices where !used.contains(index) {
            let isAnnounced = ["saat", "at", "@"].contains(key(index))
            guard let (clock, end) = clock(at: isAnnounced ? index + 1 : index, isAnnounced: isAnnounced) else { continue }
            used.formUnion(index..<end)
            return clock
        }
        return nil
    }

    private func clock(at index: Int, isAnnounced: Bool) -> (Clock, Int)? {
        guard words.indices.contains(index) else { return nil }
        if key(index) == "noon" { return (Clock(hour: 12, minute: 0, isExact: true), index + 1) }
        // "2 min" and "3 days" are no time of the day.
        guard length(at: index) == nil, let match = stem(index).wholeMatch(of: /(\d{1,2})(?:[:.](\d{2}))?(am|pm|da|de|ta|te)?/),
              let hour = Int(match.1), hour < 24 else { return nil }
        let isWritten = match.2 != nil
        var minute = match.2.flatMap { Int($0) } ?? 0
        guard minute < 60 else { return nil }
        var end = index + 1
        var half = match.3.map(String.init)
        if half == nil, ["am", "pm"].contains(key(end)) {
            half = key(end)
            end += 1
        }
        if let half, ["am", "pm"].contains(half) {
            guard (1...12).contains(hour) else { return nil }
            return (Clock(hour: hour % 12 + (half == "pm" ? 12 : 0), minute: minute, isExact: true), end)
        }
        let hasEnding = half != nil || words[index].ending.map { ["da", "de", "ta", "te"].contains($0) } == true
        var isHalfPast = false
        if !isWritten, key(end).hasPrefix("bucuk"), isAnnounced || key(end) == "bucukta" {
            isHalfPast = true
            minute = 30
            end += 1
        }
        guard isWritten || hasEnding || isAnnounced || isHalfPast else { return nil }
        // "05:30" is written like a clock with 24 hours.
        return (Clock(hour: hour, minute: minute, isExact: hour > 12 || hour == 0 || match.1.hasPrefix("0")), end)
    }

    // MARK: Days

    private static let weekdays: [String: Int] = [
        "pazar": 1, "pazartesi": 2, "sali": 3, "carsamba": 4, "persembe": 5, "cuma": 6, "cumartesi": 7,
        "sunday": 1, "monday": 2, "tuesday": 3, "wednesday": 4, "thursday": 5, "friday": 6, "saturday": 7
    ]
    private static let months: [String: Int] = {
        var months: [String: Int] = ["araliga": 12, "ocaga": 1]
        let turkish = ["ocak", "subat", "mart", "nisan", "mayis", "haziran", "temmuz", "agustos", "eylul", "ekim", "kasim", "aralik"]
        let english = ["january", "february", "march", "april", "may", "june", "july", "august", "september", "october", "november", "december"]
        for (index, name) in turkish.enumerated() { months[name] = index + 1 }
        for (index, name) in english.enumerated() {
            months[name] = index + 1
            months[String(name.prefix(3))] = index + 1
        }
        return months
    }()
    private static let endings: Set = ["", "a", "e", "i", "u", "ya", "ye", "yi", "da", "de", "ta", "te"]

    /// Finds a name with or without one of the usual endings.
    private func find(_ names: [String: Int], at index: Int) -> Int? {
        let word = stem(index)
        if let exact = names[word] { return exact }
        return names.first { word.hasPrefix($0.key) && $0.key.count > 3 && Self.endings.contains(String(word.dropFirst($0.key.count))) }?.value
    }

    private mutating func readDay(hasClock minutes: Int?) -> Date? {
        let today = calendar.startOfDay(for: now)
        for index in words.indices where !used.contains(index) {
            guard let (day, end) = day(at: index, today: today, minutes: minutes) else { continue }
            used.formUnion(index..<end)
            return day
        }
        return nil
    }

    private func day(at index: Int, today: Date, minutes: Int?) -> (Date, Int)? {
        switch key(index) {
        case "tonight": return (today, index + 1)
        case "bu" where ["aksam", "gece", "sabah"].contains(stem(index + 1)): return (today, index + 2)
        case "this" where ["evening", "morning", "afternoon"].contains(key(index + 1)): return (today, index + 2)
        case "day" where key(index + 1) == "after" && key(index + 2) == "tomorrow": return (adding(2, to: today), index + 3)
        case "the" where key(index + 1) == "day" && key(index + 2) == "after" && key(index + 3) == "tomorrow": return (adding(2, to: today), index + 4)
        case "obur" where stem(index + 1).hasPrefix("gun"): return (adding(2, to: today), index + 2)
        case "haftaya": return week(after: index + 1, today: today)
        case "next" where key(index + 1) == "week", "gelecek" where stem(index + 1).hasPrefix("hafta"), "onumuzdeki" where stem(index + 1).hasPrefix("hafta"):
            return week(after: index + 2, today: today)
        case "bu", "gelecek", "onumuzdeki", "this", "next", "on", "by":
            guard let weekday = find(Self.weekdays, at: index + 1) else { return date(at: index + 1, today: today).map { ($0, $1) } }
            return (upcoming(weekday, today: today, minutes: minutes), index + 2)
        default: break
        }
        if ["bugun", "bugune", "today"].contains(stem(index)) { return (today, index + 1) }
        if ["yarin", "yarina", "tomorrow"].contains(stem(index)) { return (adding(1, to: today), index + 1) }
        if let (range, unit) = delay(at: index), case .days(let days) = unit { return (adding(days, to: today), range.upperBound) }
        if let weekday = find(Self.weekdays, at: index) { return (upcoming(weekday, today: today, minutes: minutes), index + 1) }
        return date(at: index, today: today)
    }

    /// The next time this day of the week comes. Today only counts for a time that is still ahead.
    private func upcoming(_ weekday: Int, today: Date, minutes: Int?) -> Date {
        let distance = (weekday - calendar.component(.weekday, from: today) + 7) % 7
        if distance == 0, let minutes, today + Double(minutes) * 60 > now { return today }
        return adding(distance == 0 ? 7 : distance, to: today)
    }

    /// "haftaya" alone is a week from now, and "haftaya cuma" the Friday after the coming Monday.
    private func week(after index: Int, today: Date) -> (Date, Int) {
        guard let weekday = find(Self.weekdays, at: index) else { return (adding(7, to: today), index) }
        let sinceMonday = (calendar.component(.weekday, from: today) + 5) % 7
        return (adding(7 - sinceMonday + (weekday + 5) % 7, to: today), index + 1)
    }

    /// "27 Aralık", "December 27", "27/12", each with or without a year.
    private func date(at index: Int, today: Date) -> (Date, Int)? {
        if let match = stem(index).wholeMatch(of: /(\d{1,2})[\/.](\d{1,2})(?:[\/.](\d{4}))?/) {
            guard let day = Int(match.1), let month = Int(match.2) else { return nil }
            return date(day, month, match.3.flatMap { Int($0) }, today: today).map { ($0, index + 1) }
        }
        let first = dayNumber(index), second = dayNumber(index + 1)
        guard let (day, month) = first.flatMap({ day in find(Self.months, at: index + 1).map { (day, $0) } })
            ?? second.flatMap({ day in find(Self.months, at: index).map { (day, $0) } }) else { return nil }
        let year = Int(stem(index + 2)).flatMap { (2000...2100).contains($0) ? $0 : nil }
        return date(day, month, year, today: today).map { ($0, index + (year == nil ? 2 : 3)) }
    }

    private func dayNumber(_ index: Int) -> Int? {
        guard let match = stem(index).wholeMatch(of: /(\d{1,2})(?:st|nd|rd|th)?/) else { return nil }
        return Int(match.1)
    }

    /// Without a year it is the next one that comes. A 30th of February is none.
    private func date(_ day: Int, _ month: Int, _ year: Int?, today: Date) -> Date? {
        guard (1...12).contains(month), (1...31).contains(day) else { return nil }
        let thisYear = calendar.component(.year, from: today)
        for candidate in year.map({ [$0] }) ?? Array(thisYear...thisYear + 8) {
            let parts = DateComponents(year: candidate, month: month, day: day)
            guard let date = calendar.date(from: parts), calendar.component(.day, from: date) == day, calendar.component(.month, from: date) == month else { continue }
            if year != nil || date >= today { return date }
        }
        return nil
    }

    // MARK: The rest

    /// Small words that only make sense beside the moment, and the ones that ask for a reminder.
    private mutating func useWordsBesideMoment(hasClock: Bool) {
        if !used.isEmpty {
            let after: Set = ["gunu", "kadar", "icin"]
            for index in words.indices where !used.contains(index) && after.contains(key(index)) && used.contains(index - 1) { used.insert(index) }
        }
        if hasClock {
            for index in words.indices where !used.contains(index) && Self.parts[stem(index)] != nil && (used.contains(index - 1) || used.contains(index + 1)) {
                used.insert(index)
            }
        }
    }

    var title: String {
        var left = words.indices.filter { !used.contains($0) && !words[$0].key.isEmpty }
        for opening in [["remind", "me", "to"], ["remind", "me"], ["bana"]] where left.prefix(opening.count).map(key) == opening {
            left.removeFirst(opening.count)
            break
        }
        if let last = left.last, key(last).hasPrefix("hatirlat") { left.removeLast() }
        return left.map { String(text[words[$0].range]) }.joined(separator: " ").trimmingCharacters(in: CharacterSet(charactersIn: ",;:-– "))
    }
}
