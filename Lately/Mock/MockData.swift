import SwiftUI

enum MockData {
    static let tracks = [
        Track(title: "Slow Horizon", artist: "Neon Harbor", duration: 214, colors: [.orange, .pink, .purple]),
        Track(title: "Paper Satellites", artist: "Mira Vale", duration: 187, colors: [.cyan, .blue, .indigo]),
        Track(title: "Late Train Home", artist: "The Quiet Hours", duration: 242, colors: [.mint, .teal, .green])
    ]

    static let metrics = [
        SystemMetric(name: "CPU", symbol: "cpu", value: 0.26),
        SystemMetric(name: "RAM", symbol: "memorychip", value: 0.74),
        SystemMetric(name: "SSD", symbol: "internaldrive", value: 0.86),
        SystemMetric(name: "Battery", symbol: "battery.75percent", value: 0.68, warnsWhenHigh: false)
    ]

    static let networks = [
        DetailItem(title: "Home", subtitle: "Connected", symbol: "wifi", color: .blue),
        DetailItem(title: "Campus", subtitle: "Secure", symbol: "wifi", color: .blue),
        DetailItem(title: "Phone Hotspot", subtitle: "Personal hotspot", symbol: "personalhotspot", color: .green),
        DetailItem(title: "Cafe Guest", subtitle: "Open network", symbol: "wifi.exclamationmark", color: .orange)
    ]

    static let outputs = [
        DetailItem(title: "Headphones", subtitle: "Bluetooth, 80%", symbol: "headphones", color: .blue),
        DetailItem(title: "MacBook Speakers", subtitle: "Built-in", symbol: "laptopcomputer", color: .gray),
        DetailItem(title: "Living Room", subtitle: "AirPlay", symbol: "homepod.fill", color: .purple)
    ]

    static let processes = [
        DetailItem(title: "Simulator", subtitle: "1.8 GB memory", symbol: "iphone", color: .blue, value: 0.14),
        DetailItem(title: "Browser", subtitle: "1.2 GB memory", symbol: "globe", color: .green, value: 0.07),
        DetailItem(title: "Music", subtitle: "310 MB memory", symbol: "music.note", color: .pink, value: 0.02)
    ]

    static let forecast = [
        HourForecast(hour: "Now", symbol: "cloud.fill", temperature: 8),
        HourForecast(hour: "16", symbol: "cloud.sun.fill", temperature: 10),
        HourForecast(hour: "17", symbol: "sun.max.fill", temperature: 11),
        HourForecast(hour: "18", symbol: "cloud.fill", temperature: 9),
        HourForecast(hour: "19", symbol: "cloud.rain.fill", temperature: 7),
        HourForecast(hour: "20", symbol: "cloud.moon.fill", temperature: 6)
    ]

    static let files = [
        RecentFile(name: "Lecture Notes.pdf", age: "2 min ago", symbol: "doc.richtext.fill", color: .red),
        RecentFile(name: "Screenshot.png", age: "18 min ago", symbol: "photo.fill", color: .blue),
        RecentFile(name: "Week 1.zip", age: "1 hr ago", symbol: "doc.zipper", color: .orange),
        RecentFile(name: "Budget.xlsx", age: "Yesterday", symbol: "tablecells.fill", color: .green)
    ]
}
