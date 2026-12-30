import Foundation
import Testing
@testable import IslandCore

struct AgentRecordTests {
    let now = Date(timeIntervalSince1970: 1_800_000_000)

    private func record(_ json: String) -> AgentRecord? { AgentRecord(session: "s", data: Data(json.utf8)) }

    @Test func readsWhatTheScriptWrites() {
        let record = record(#"{"state":"waiting","folder":"my \"odd\" app","updated":1800000000}"#)
        #expect(record == AgentRecord(session: "s", state: .waiting, folder: "my \"odd\" app", updated: now))
    }

    @Test(arguments: ["", "{", "[]", "null", #"{"state":"dancing","folder":"a","updated":1}"#, #"{"state":"running"}"#,
                      #"{"state":"running","folder":"a","updated":1e300}"#, #"{"state":"waiting","folder":"a","updated":-1e300}"#])
    func damagedFilesAreIgnored(json: String) {
        #expect(record(json) == nil)
    }

    @Test func oversizedFilesAreIgnored() {
        #expect(record(#"{"state":"running","updated":1,"folder":""# + String(repeating: "a", count: 5000) + "\"}") == nil)
    }

    @Test func controlCharactersAreDropped() {
        #expect(record(#"{"state":"running","updated":1,"folder":"a\n\u001bb"}"#)?.folder == "ab")
    }

    @Test func staleWorkDisappears() {
        let activity = AgentRecord(session: "s", state: .running, folder: "a", updated: now).activity
        #expect(activity.isVisible(at: now + 29 * 60))
        #expect(!activity.isVisible(at: now + 30 * 60))
    }

    @Test func onlyNewQuestionsAreNews() {
        var limiter = AnnouncementLimiter()
        func step(_ state: AgentRecord.State, _ seconds: Double) -> Activity.Kind? {
            let time = now + seconds
            return limiter.next(in: [AgentRecord(session: "s", state: state, folder: "a", updated: time).activity], at: time)?.kind
        }
        #expect(step(.running, 0) == nil)
        #expect(step(.waiting, 1) == .agentWaiting)
        #expect(step(.running, 2) == nil)
        #expect(step(.waiting, 3) == .agentWaiting)
        #expect(step(.finished, 4) == .agentFinished)
        #expect(step(.finished, 60) == nil)
    }
}
