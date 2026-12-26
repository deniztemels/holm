import Foundation

/// Who listens. Holm only asks whether the microphone is on and never hears anything itself.
public enum MicrophoneUse {
    /// Calls and websites use a helper of macOS, which would say nothing by its own name.
    private static let helpers = ["avconferenced": "FaceTime", "com.apple.WebKit.GPU": "A website"]

    /// What to call the program at a path. Nothing for the parts of macOS that listen for Siri or for dictation.
    public static func name(ofProgramAt path: String) -> String? {
        let parts = path.split(separator: "/").map(String.init)
        guard let program = parts.last else { return nil }
        if let known = helpers[program] { return known }
        if ["/System/Library/", "/System/Volumes/", "/System/Cryptexes/", "/usr/libexec/", "/usr/sbin/"].contains(where: path.hasPrefix) { return nil }
        // The outermost app. A browser listens through a helper app inside of itself.
        guard let app = parts.first(where: { $0.hasSuffix(".app") }) else { return program }
        return String(app.dropLast(4))
    }

    /// A camera shows more than a microphone hears, so it gives the symbol and the color. macOS does not tell who uses it,
    /// but whoever listens at the same time is most likely the one.
    public static func activities(for programs: [String], isMuted: Bool, cameras: [String] = []) -> [Activity] {
        guard let first = programs.first else {
            guard let camera = cameras.first else { return [] }
            return [Activity(id: "camera", kind: .camera, title: "Camera is on", detail: cameras.count == 1 ? camera : "\(camera) and \(cameras.count - 1) more")]
        }
        let hasCamera = !cameras.isEmpty
        return [Activity(
            id: "microphone", kind: hasCamera ? .camera : .microphone, title: programs.count == 1 ? first : "\(first) and \(programs.count - 1) more",
            detail: isMuted ? hasCamera ? "Camera, mic is muted" : "Microphone is muted" : hasCamera ? "Camera and microphone" : "Uses the microphone",
            action: isMuted ? .unmuteMicrophone : .muteMicrophone, symbol: isMuted && !hasCamera ? "mic.slash.fill" : nil
        )]
    }
}
