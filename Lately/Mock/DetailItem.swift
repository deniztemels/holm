import SwiftUI

struct DetailItem: Identifiable {
    var title: String
    var subtitle: String
    var symbol: String
    var color: Color
    var value: Double?

    var id: String { title }
}
