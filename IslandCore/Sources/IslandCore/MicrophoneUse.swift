/// Who listens. Reading this needs no permission, and nothing is ever recorded.
public enum MicrophoneUse {
    /// macOS itself waits for its own call words. That is not news.
    private static let ignored: Set<String> = ["com.apple.CoreSpeech", "com.apple.corespeechd"]

    /// Bundle identifiers of the processes that take sound in right now.
    public static func listener(among processes: [String]) -> String? {
        processes.filter { !ignored.contains($0) }.min()
    }
}
