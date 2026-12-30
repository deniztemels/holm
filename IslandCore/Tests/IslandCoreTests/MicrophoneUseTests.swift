import Testing
@testable import IslandCore

struct MicrophoneUseTests {
    @Test(arguments: [
        ("/Applications/zoom.us.app/Contents/MacOS/zoom.us", "zoom.us"),
        ("/Applications/Google Chrome.app/Contents/Frameworks/X.framework/Helpers/Google Chrome Helper.app/Contents/MacOS/Google Chrome Helper", "Google Chrome"),
        ("/System/Applications/VoiceMemos.app/Contents/MacOS/VoiceMemos", "VoiceMemos"),
        ("/usr/libexec/avconferenced", "FaceTime"),
        ("/System/Volumes/Preboot/Cryptexes/OS/System/Library/Frameworks/WebKit.framework/Versions/A/XPCServices/com.apple.WebKit.GPU.xpc/Contents/MacOS/com.apple.WebKit.GPU", "A website"),
        ("/opt/homebrew/bin/ffmpeg", "ffmpeg")
    ])
    func programsHaveTheNameOfTheirApp(path: String, name: String) {
        #expect(MicrophoneUse.name(ofProgramAt: path) == name)
    }

    @Test(arguments: ["", "/System/Library/PrivateFrameworks/CoreSpeech.framework/corespeechd", "/System/Library/CoreServices/Siri.app/Contents/MacOS/Siri", "/usr/libexec/audiomxd"])
    func partsOfMacOSStayOut(path: String) {
        #expect(MicrophoneUse.name(ofProgramAt: path) == nil)
    }

    @Test func theButtonDoesTheOpposite() {
        #expect(MicrophoneUse.activities(for: [], isMuted: true).isEmpty)
        #expect(MicrophoneUse.activities(for: ["Zoom"], isMuted: false).first?.action == .muteMicrophone)
        #expect(MicrophoneUse.activities(for: ["Zoom", "FaceTime"], isMuted: true).first?.action == .unmuteMicrophone)
        #expect(MicrophoneUse.activities(for: ["Zoom", "FaceTime"], isMuted: true).first?.title == "Zoom and 1 more")
    }

    @Test func findsTheMicrophonesThatAreUsed() {
        #expect(MicrophoneUse.microphones(behind: [], standard: 1) == [1])
        // Another one than the standard one.
        #expect(MicrophoneUse.microphones(behind: [.microphone(2)], standard: 1) == [2])
        #expect(MicrophoneUse.microphones(behind: [.microphone(2), .group([3, 4])], standard: 1) == [2, 3, 4])
        #expect(MicrophoneUse.microphones(behind: [.microphone(2), .unclear], standard: 1) == [1, 2])
        #expect(MicrophoneUse.microphones(behind: [.group([])], standard: 1) == [1])
        #expect(MicrophoneUse.microphones(behind: [.unclear], standard: nil).isEmpty)
    }

    @Test func aCameraSaysSoWithAndWithoutAMicrophone() {
        let alone = MicrophoneUse.activities(for: [], isMuted: false, cameras: ["FaceTime HD Camera"])
        #expect(alone.map(\.kind) == [.camera] && alone[0].detail == "FaceTime HD Camera" && alone[0].action == nil)
        let call = MicrophoneUse.activities(for: ["Zoom"], isMuted: false, cameras: ["FaceTime HD Camera"])
        #expect(call.map(\.kind) == [.camera] && call[0].title == "Zoom" && call[0].action == .muteMicrophone)
        // Muted, but still seen.
        let muted = MicrophoneUse.activities(for: ["Zoom"], isMuted: true, cameras: ["A"])
        #expect(muted[0].kind == .camera && muted[0].symbol == nil && muted[0].action == .unmuteMicrophone)
        #expect(!Activity.Kind.camera.isAnnounced && !Activity.Kind.camera.givesWayToMusic)
    }

    @Test func standsBetweenTimerAndMusic() {
        #expect(Activity.Kind.breakRunning.priority < Activity.Kind.microphone.priority)
        #expect(Activity.Kind.microphone.priority < Activity.Kind.music.priority)
    }
}
