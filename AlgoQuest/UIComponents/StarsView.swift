import SwiftUI

struct StarsView: View {
    let count: Int
    var font: Font = .caption
    /// Stars pop in one after another once this time has passed.
    var popDelay: Double?
    @State private var shown = false
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    var body: some View {
        HStack(spacing: 2) {
            ForEach(1...3, id: \.self) { index in
                Image(systemName: index <= count ? "star.fill" : "star")
                    .scaleEffect(isHidden ? 0.01 : 1)
                    .animation(
                        .spring(duration: 0.4, bounce: 0.6).delay((popDelay ?? 0) + Double(index) * 0.2), value: shown
                    )
            }
        }
        .font(font)
        .foregroundStyle(Color(hex: 0xE0A000))
        .accessibilityElement(children: .ignore)
        .accessibilityLabel("\(count) of 3 stars")
        .onAppear { shown = true }
    }

    private var isHidden: Bool { popDelay != nil && !reduceMotion && !shown }
}
