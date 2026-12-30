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

    /// What a program listens to.
    public enum Input: Equatable, Sendable {
        case microphone(UInt32)
        /// Made of several devices. These are the ones that can hear.
        case group([UInt32])
        /// Exists only in software, so nobody knows which microphone is behind it.
        case unclear
    }

    /// All that have to be silent so that nobody is heard. The standard one stands in for what is not known.
    public static func microphones(behind inputs: [Input], standard: UInt32?) -> Set<UInt32> {
        var found: Set<UInt32> = []
        var isCertain = !inputs.isEmpty
        for input in inputs {
            switch input {
            case .microphone(let device): found.insert(device)
            case .group(let devices) where !devices.isEmpty: found.formUnion(devices)
            case .group, .unclear: isCertain = false
            }
        }
        if !isCertain, let standard { found.insert(standard) }
        return found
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
