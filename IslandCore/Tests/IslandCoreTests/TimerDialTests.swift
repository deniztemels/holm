import Testing
@testable import IslandCore

struct TimerDialTests {
    @Test func theFirstTouchChangesNothing() {
        var dial = TimerDial(minutes: 25)
        let first = dial.turn(to: 0.9)
        #expect(!first)
        #expect(dial.minutes == 25)
        let second = dial.turn(to: 0.95)
        #expect(second)
        #expect(dial.minutes == 28)
    }

    @Test func itTurnsPastAnHourAndStopsAtTheEnds() {
        var dial = TimerDial(minutes: 50)
        dial.turn(to: 0.8)
        dial.turn(to: 0.05)
        #expect(dial.minutes == 65)
        for step in 1...40 { dial.turn(to: (0.05 + Double(step) * 0.1).truncatingRemainder(dividingBy: 1)) }
        #expect(dial.minutes == 180)
        dial.release()
        dial.turn(to: 0.5)
        for step in 1...60 { dial.turn(to: (10.5 - Double(step) * 0.1).truncatingRemainder(dividingBy: 1)) }
        #expect(dial.minutes == 1)
    }

    @Test func onlyAnAppThatListensCounts() {
        #expect(MicrophoneUse.listener(among: ["com.apple.CoreSpeech"]) == nil)
        #expect(MicrophoneUse.listener(among: ["us.zoom.xos", "com.apple.CoreSpeech"]) == "us.zoom.xos")
    }
}
