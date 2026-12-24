import Foundation

/// What macOS itself says about connected devices. Asking the Bluetooth framework would need a permission.
nonisolated enum BluetoothReport {
    /// Takes about a tenth of a second, so it belongs away from the main thread.
    static func read() -> Data? {
        let process = Process()
        let output = Pipe()
        process.executableURL = URL(filePath: "/usr/sbin/system_profiler")
        process.arguments = ["SPBluetoothDataType", "-json", "-timeout", "3"]
        process.standardOutput = output
        process.standardError = FileHandle.nullDevice
        guard (try? process.run()) != nil else { return nil }
        let data = try? output.fileHandleForReading.readToEnd()
        process.waitUntilExit()
        return process.terminationStatus == 0 ? data : nil
    }
}
