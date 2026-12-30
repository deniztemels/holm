import Foundation
import Testing
@testable import IslandCore

/// It is Friday, December 25, 2026, 13:30 in Istanbul.
struct QuickEntryTests {
    private let calendar: Calendar
    private let now: Date

    init() throws {
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = try #require(TimeZone(identifier: "Europe/Istanbul"))
        self.calendar = calendar
        now = try #require(calendar.date(from: DateComponents(year: 2026, month: 12, day: 25, hour: 13, minute: 30, second: 20)))
    }

    /// "title | 2026-12-26 14:00", without a time for a whole day.
    private func read(_ text: String, at now: Date? = nil) -> String {
        guard let entry = QuickEntry(text, now: now ?? self.now, calendar: calendar) else { return "nothing" }
        switch entry.meaning {
        case .timer(let minutes): return "timer \(minutes)"
        case .tooLong: return "too long"
        case .untitled: return "untitled"
        case .reminder(let title, let due, let hasTime):
            let c = calendar.dateComponents([.year, .month, .day, .hour, .minute], from: due)
            let day = String(format: "%04d-%02d-%02d", c.year ?? 0, c.month ?? 0, c.day ?? 0)
            return "\(title) | \(day)" + (hasTime ? String(format: " %02d:%02d", c.hour ?? 0, c.minute ?? 0) : "")
        }
    }

    @Test(arguments: [
        ("25 dk", "timer 25"), ("25dk", "timer 25"), ("25 min", "timer 25"), ("1 saat", "timer 60"), ("1.5 saat", "timer 90"), ("1,5 saat", "timer 90"),
        ("1 saat 20 dk", "timer 80"), ("1 hour and 20 minutes", "timer 80"), ("yarım saat", "timer 30"), ("half an hour", "timer 30"),
        ("10 dk timer", "timer 10"), ("timer 10 min", "timer 10"), ("25 DAKİKA", "timer 25"), ("4 saat", "too long")
    ]) func readsTimers(text: String, meaning: String) { #expect(read(text) == meaning) }

    @Test(arguments: [
        ("yarın 14:00 dişçi", "dişçi | 2026-12-26 14:00"), ("dişçi yarın 14.00", "dişçi | 2026-12-26 14:00"), ("tomorrow 2pm dentist", "dentist | 2026-12-26 14:00"),
        // As it comes from the microphone.
        ("Yarın saat 14:00'te dişçi", "dişçi | 2026-12-26 14:00"), ("Tomorrow at 2 PM dentist", "dentist | 2026-12-26 14:00"),
        ("Call mom on Sunday at 3", "Call mom | 2026-12-27 15:00"), ("Yarım saat sonra fırını kapat", "fırını kapat | 2026-12-25 14:00"),
        ("In 20 minutes take the cake out", "take the cake out | 2026-12-25 13:50"),
        ("call mom at 5", "call mom | 2026-12-25 17:00"), ("saat 3'te toplantı", "toplantı | 2026-12-25 15:00"), ("toplantı 15:00'te", "toplantı | 2026-12-25 15:00"),
        ("yarın 10’da sunum", "sunum | 2026-12-26 10:00"), ("yarın 05:30 uçak", "uçak | 2026-12-26 05:30"), ("akşam 8'de film", "film | 2026-12-25 20:00"),
        ("yarın sabah 9'da koşu", "koşu | 2026-12-26 09:00"), ("saat 3 buçukta çay", "çay | 2026-12-25 15:30"), ("tomorrow at noon lunch", "lunch | 2026-12-26 12:00"),
        ("bu gece 2'de maç", "maç | 2026-12-26 02:00"), ("lunch 12 pm", "lunch | 2026-12-26 12:00")
    ]) func readsTimes(text: String, meaning: String) { #expect(read(text) == meaning) }

    @Test(arguments: [
        // Gone for today: the evening if that is still ahead, and else tomorrow.
        ("8'de ara", "ara | 2026-12-25 20:00"), ("08:00 ilaç", "ilaç | 2026-12-26 08:00"), ("13:00 yemek", "yemek | 2026-12-26 13:00"), ("bugün 13:00 yemek", "yemek | 2026-12-25 13:00")
    ]) func looksAhead(text: String, meaning: String) { #expect(read(text) == meaning) }

    @Test(arguments: [
        ("pazartesi rapor", "rapor | 2026-12-28"), ("raporu cumartesiye bitir", "raporu bitir | 2026-12-26"), ("friday report", "report | 2027-01-01"),
        ("cuma 10'da final", "final | 2027-01-01 10:00"), ("cuma 18:00 final", "final | 2026-12-25 18:00"), ("cuma günü 18:00 final", "final | 2026-12-25 18:00"),
        ("haftaya salı sınav", "sınav | 2026-12-29"), ("haftaya ödev", "ödev | 2027-01-01"), ("haftaya cuma sınav", "sınav | 2027-01-01"),
        ("öbür gün market", "market | 2026-12-27"), ("day after tomorrow shopping", "shopping | 2026-12-27"), ("the day after tomorrow dentist", "dentist | 2026-12-27"), ("bugün spor", "spor | 2026-12-25"), ("tonight laundry", "laundry | 2026-12-25"),
        ("3 gün sonra kitabı iade et", "kitabı iade et | 2026-12-28"), ("pay rent in 2 weeks", "pay rent | 2027-01-08"),
        ("27 Aralık 15:00 kargo", "kargo | 2026-12-27 15:00"), ("27 Aralık'ta kargo", "kargo | 2026-12-27"), ("December 27 parcel", "parcel | 2026-12-27"), ("parcel on Jan 3rd", "parcel | 2027-01-03"),
        ("3 Mart doğum günü", "doğum günü | 2027-03-03"), ("27/12 kargo", "kargo | 2026-12-27"), ("1.2.2028 kira", "kira | 2028-02-01"), ("29 Şubat parti", "parti | 2028-02-29")
    ]) func readsDays(text: String, meaning: String) { #expect(read(text) == meaning) }

    /// It is Friday morning, and later today is still this Friday.
    @Test(arguments: [
        ("cuma akşam 8'de yemek", "yemek | 2026-12-25 20:00"), ("cuma 3'te toplantı", "toplantı | 2026-12-25 15:00"), ("friday at 3 dentist", "dentist | 2026-12-25 15:00"),
        ("friday 3pm dentist", "dentist | 2026-12-25 15:00"), ("cuma 9'da koşu", "koşu | 2027-01-01 09:00"), ("cuma sabah 9'da koşu", "koşu | 2027-01-01 09:00"),
        ("cuma gece 12'de maç", "maç | 2026-12-26 00:00"), ("cuma gece 11'de film", "film | 2026-12-25 23:00"), ("pazartesi 3'te toplantı", "toplantı | 2026-12-28 15:00")
    ]) func knowsTheHourBeforeTheDay(text: String, meaning: String) { #expect(read(text, at: now - 3.5 * 3600) == meaning) }

    @Test(arguments: [
        ("25 dk sonra ilacı al", "ilacı al | 2026-12-25 13:55"), ("in 20 minutes tea", "tea | 2026-12-25 13:50"), ("fırını kapat 1 saat 10 dk sonra", "fırını kapat | 2026-12-25 14:40")
    ]) func readsDelays(text: String, meaning: String) { #expect(read(text) == meaning) }

    /// Numbers and small words that say nothing about a moment stay in the title.
    @Test(arguments: [
        ("süt al", "süt al | 2026-12-25"), ("2 ekmek al", "2 ekmek al | 2026-12-25"), ("30 dk yürüyüş", "30 dk yürüyüş | 2026-12-25"), ("yarın akşam yemeği hazırla", "akşam yemeği hazırla | 2026-12-26"),
        ("saat al", "saat al | 2026-12-25"), ("math 201 çalış yarın", "math 201 çalış | 2026-12-26"), ("look at 3 photos", "look photos | 2026-12-25 15:00"), ("31 Şubat x", "31 Şubat x | 2026-12-25"),
        ("remind me to call Ada tomorrow", "call Ada | 2026-12-26"), ("yarın çöpü atmayı hatırlat", "çöpü atmayı | 2026-12-26"), ("Mayıs raporu", "Mayıs raporu | 2026-12-25")
    ]) func keepsTheRest(text: String, meaning: String) { #expect(read(text) == meaning) }

    @Test func needsWords() {
        #expect(read("   ") == "nothing")
        #expect(read("yarın 14:00") == "untitled")
        #expect(read("in 20 minutes") == "untitled")
    }

    @Test func marksTheMoment() throws {
        let text = "dişçi yarın saat 14:00"
        let entry = try #require(QuickEntry(text, now: now, calendar: calendar))
        #expect(entry.understood.map { text[$0] } == ["yarın", "saat", "14:00"])
    }

    /// Typed letter by letter, nothing on the way may trip it.
    @Test func survivesEveryBeginning() {
        let text = "27 Aralık 2027 saat 10:30'da 1.5 saat 25dk 31/02 12.12.12 @ ''' haftaya önümüzdeki in 5"
        for end in text.indices { _ = QuickEntry(String(text[..<end]), now: now, calendar: calendar) }
    }
}
