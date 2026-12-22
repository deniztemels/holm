import SwiftUI

struct RecentFile: Identifiable {
    var name: String
    var age: String
    var symbol: String
    var color: Color

    var id: String { name }
}
