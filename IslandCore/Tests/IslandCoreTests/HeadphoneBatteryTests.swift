import Foundation
import Testing
@testable import IslandCore

struct HeadphoneBatteryTests {
    private func report(_ levels: String, list: String = "device_connected") -> Data {
        Data("""
        {"SPBluetoothDataType":[{"controller_properties":{},"\(list)":[
            {"Keyboard":{"device_address":"11:22:33:44:55:66","device_batteryLevelMain":"80%"}},
            {"Buds":{"device_address":"AA:BB:CC:DD:EE:0F"\(levels)}}
        ]}]}
        """.utf8)
    }

    @Test func theEmptierEarbudCounts() {
        let data = report(#","device_batteryLevelCase":"1%","device_batteryLevelLeft":"52%","device_batteryLevelRight":"49%""#)
        #expect(HeadphoneBattery.level(in: data, for: "AABBCCDDEE0F") == 0.49)
    }

    @Test func thePercentSignMayComeFirst() {
        #expect(HeadphoneBattery.level(in: report(#","device_batteryLevelLeft":"%7""#), for: "aa-bb-cc-dd-ee-0f") == 0.07)
    }

    @Test func headphonesWithOneBatteryCountToo() {
        #expect(HeadphoneBattery.level(in: report(#","device_batteryLevelMain":"100%""#), for: "AABBCCDDEE0F") == 1)
    }

    @Test func nothingIsGuessed() {
        #expect(HeadphoneBattery.level(in: report(""), for: "AABBCCDDEE0F") == nil)
        #expect(HeadphoneBattery.level(in: report(#","device_batteryLevelLeft":"""#), for: "AABBCCDDEE0F") == nil)
        #expect(HeadphoneBattery.level(in: report(#","device_batteryLevelCase":"90%""#), for: "AABBCCDDEE0F") == nil)
        #expect(HeadphoneBattery.level(in: report(#","device_batteryLevelLeft":"50%""#, list: "device_not_connected"), for: "AABBCCDDEE0F") == nil)
        #expect(HeadphoneBattery.level(in: Data("no report".utf8), for: "AABBCCDDEE0F") == nil)
    }

    @Test func onlyBluetoothOutputsHaveAnAddress() {
        #expect(HeadphoneBattery.address(inOutput: "aa-bb-cc-dd-ee-0f:output") == "AABBCCDDEE0F")
        #expect(HeadphoneBattery.address(inOutput: "BuiltInSpeakerDevice") == nil)
        #expect(HeadphoneBattery.address(inOutput: "AABBCCDD-0000-1111-2222-333344445555") == nil)
    }
}
