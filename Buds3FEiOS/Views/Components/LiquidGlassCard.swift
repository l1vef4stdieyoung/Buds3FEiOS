import SwiftUI

struct LiquidGlassSurface<Content: View>: View {
    var cornerRadius: CGFloat = 28
    var padding: CGFloat = 20
    var interactive: Bool = false
    @ViewBuilder var content: () -> Content

    var body: some View {
        let shape = RoundedRectangle(cornerRadius: cornerRadius, style: .continuous)
        content()
            .padding(padding)
            .glassEffect(
                interactive ? .regular.interactive() : .regular,
                in: shape
            )
    }
}

struct StatusPillView: View {
    let icon: String
    let text: String
    let tint: Color

    var body: some View {
        Label {
            Text(text)
                .font(.footnote.weight(.semibold))
        } icon: {
            Image(systemName: icon)
                .font(.footnote.weight(.semibold))
                .foregroundStyle(tint)
        }
        .padding(.horizontal, 14)
        .padding(.vertical, 8)
        .glassEffect(.regular, in: Capsule())
    }
}
