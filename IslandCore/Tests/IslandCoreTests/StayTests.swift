import Foundation
import Testing
@testable import IslandCore

struct StayTests {
    private let now = Date(timeIntervalSinceReferenceDate: 0)
    private let chat = Stay.App(id: "chat", name: "Chat")
    private let mail = Stay.App(id: "mail", name: "Mail")

    @Test func movesFreelyBetweenTheChosenApps() throws {
        let claude = Stay.App(id: "claude", name: "Claude")
        var stay = try #require(Stay(in: [chat, claude]))
        #expect(stay.answer(to: claude, at: now) == .nothing)
        #expect(stay.answer(to: mail, at: now) == .comeBack)
        #expect(stay.current == claude)
        #expect(stay.order == [claude, chat])
    }

    @Test func takesAnyNumberOfAppsButNeverNone() {
        #expect(Stay(in: []) == nil)
        #expect(Stay(in: (0..<12).map { Stay.App(id: "\($0)", name: "") })?.apps.count == 12)
    }

    @Test func comesBackFromAnotherApp() throws {
        var stay = try #require(Stay(in: [chat]))
        #expect(stay.answer(to: mail, at: now) == .comeBack)
        #expect(stay.answer(to: chat, at: now) == .nothing)
        #expect(stay.answer(to: mail, at: now + 60) == .comeBack)
    }

    @Test func leavesMacOSAlone() throws {
        var stay = try #require(Stay(in: [chat]))
        #expect(stay.answer(to: Stay.App(id: "password", name: "Password", isRegular: false), at: now) == .nothing)
    }

    @Test func givesUpAgainstAnAppThatFightsBack() throws {
        var stay = try #require(Stay(in: [chat]))
        let answers = (0..<12).map { stay.answer(to: mail, at: now + Double($0) * 0.45) }
        #expect(answers.prefix(10).allSatisfy { $0 == .comeBack })
        #expect(answers[10] == .giveUp)
    }

    @Test func aPersonWhoTriesOftenIsStillBroughtBack() throws {
        var stay = try #require(Stay(in: [chat]))
        #expect((0..<40).allSatisfy { stay.answer(to: mail, at: now + Double($0) * 0.7) == .comeBack })
    }

    @Test func theNoticeStaysOutOfTheClosedIsland() {
        #expect(Activity.Kind.stay.isNotice && Activity.Kind.stay.isImportant)
        #expect(!Activity.Kind.stay.isAnnounced)
        #expect(ActivityGroup(.stay) == .timer)
    }
}
