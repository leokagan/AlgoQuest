import SwiftUI

struct StarsView: View {
    let count: Int
    var font: Font = .caption

    var body: some View {
        HStack(spacing: 2) {
            ForEach(1...3, id: \.self) { index in
                Image(systemName: index <= count ? "star.fill" : "star")
            }
        }
        .font(font)
        .foregroundStyle(Color(hex: 0xE0A000))
        .accessibilityElement(children: .ignore)
        .accessibilityLabel("\(count) of 3 stars")
    }
}
