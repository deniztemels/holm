import SwiftUI

struct FilesDetail: View {
    var body: some View {
        VStack(spacing: 4) {
            ForEach(MockData.files) { file in
                DetailRow(item: DetailItem(title: file.name, subtitle: file.age, symbol: file.symbol, color: file.color))
            }
        }
    }
}
