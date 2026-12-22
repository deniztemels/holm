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

    static let files = [
        RecentFile(name: "Lecture Notes.pdf", age: "2 min ago", symbol: "doc.richtext.fill", color: .red),
        RecentFile(name: "Screenshot.png", age: "18 min ago", symbol: "photo.fill", color: .blue),
        RecentFile(name: "Week 1.zip", age: "1 hr ago", symbol: "doc.zipper", color: .orange),
        RecentFile(name: "Budget.xlsx", age: "Yesterday", symbol: "tablecells.fill", color: .green)
    ]
}
