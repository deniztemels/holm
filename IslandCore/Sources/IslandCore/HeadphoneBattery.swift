import Foundation

/// Reads the battery of headphones from the report of macOS about its Bluetooth devices.
public enum HeadphoneBattery {
    /// Low enough to be charged before the next call.
    public static let low = 0.2

    /// The sound system writes the address of a device in front of `:output`.
    public static func address(inOutput identifier: String) -> String? {
        let address = normalized(String(identifier.prefix { $0 != ":" }))
        return address.count == 12 && identifier.contains(":") ? address : nil
    }

    /// Of two earbuds the emptier one counts, because it is the one that will stop first.
    public static func level(in report: Data, for address: String) -> Double? {
        guard let root = try? JSONSerialization.jsonObject(with: report) as? [String: Any],
              let controllers = root["SPBluetoothDataType"] as? [[String: Any]] else { return nil }
        let devices = controllers.flatMap { $0["device_connected"] as? [[String: Any]] ?? [] }.flatMap(\.values)
        let device = devices.lazy.compactMap { $0 as? [String: Any] }.first { ($0["device_address"] as? String).map(normalized) == normalized(address) }
        guard let device else { return nil }
        let buds = ["device_batteryLevelLeft", "device_batteryLevelRight"].compactMap { percent(device[$0]) }
        return buds.min() ?? percent(device["device_batteryLevelMain"])
    }

    /// The percent sign stands on the other side in some languages.
    private static func percent(_ value: Any?) -> Double? {
        guard let text = value as? String, let number = Double(text.filter(\.isNumber)), number <= 100 else { return nil }
        return number / 100
    }

    private static func normalized(_ address: String) -> String {
        let digits = address.filter { $0 != "-" && $0 != ":" }
        return digits.allSatisfy(\.isHexDigit) ? digits.uppercased() : ""
    }
}
