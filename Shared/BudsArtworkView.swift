import SwiftUI

/// Minimal stem-style Galaxy Buds 3 FE silhouette (earbud head + silicone tip + angled blade stem).
public struct GalaxyBudFEView: View {
    public enum Side {
        case left
        case right
    }

    public let side: Side
    public var isHighlighted: Bool = true
    public var accentColor: Color = BudsTheme.accentMint
    public var size: CGFloat = 76

    public init(
        side: Side,
        isHighlighted: Bool = true,
        accentColor: Color = BudsTheme.accentMint,
        size: CGFloat = 76
    ) {
        self.side = side
        self.isHighlighted = isHighlighted
        self.accentColor = accentColor
        self.size = size
    }

    public var body: some View {
        let isLeft = side == .left
        ZStack {
            // Subtle ambient rim halo when highlighted
            if isHighlighted {
                Ellipse()
                    .fill(accentColor.opacity(0.18))
                    .frame(width: size * 0.68, height: size * 0.48)
                    .blur(radius: size * 0.14)
                    .offset(x: isLeft ? -size * 0.05 : size * 0.05, y: -size * 0.18)
            }

            // Blade stem (Buds 3 FE signature triangular-inspired angled stem)
            RoundedRectangle(cornerRadius: size * 0.09, style: .continuous)
                .fill(
                    LinearGradient(
                        colors: isHighlighted
                            ? [Color(white: 0.32), Color(white: 0.14)]
                            : [Color(white: 0.30).opacity(0.5), Color(white: 0.16).opacity(0.4)],
                        startPoint: isLeft ? .leading : .trailing,
                        endPoint: isLeft ? .trailing : .leading
                    )
                )
                .overlay(
                    RoundedRectangle(cornerRadius: size * 0.09, style: .continuous)
                        .stroke(Color.white.opacity(isHighlighted ? 0.28 : 0.12), lineWidth: 1)
                )
                .frame(width: size * 0.16, height: size * 0.62)
                .rotationEffect(.degrees(isLeft ? -7 : 7))
                .offset(x: isLeft ? size * 0.12 : -size * 0.12, y: size * 0.16)

            // Main acoustic head
            Ellipse()
                .fill(
                    RadialGradient(
                        colors: isHighlighted
                            ? [Color(white: 0.40), Color(white: 0.17), Color(white: 0.10)]
                            : [Color(white: 0.34).opacity(0.5), Color(white: 0.16).opacity(0.4)],
                        center: isLeft ? .topTrailing : .topLeading,
                        startRadius: 2,
                        endRadius: size * 0.38
                    )
                )
                .overlay(
                    Ellipse()
                        .stroke(Color.white.opacity(isHighlighted ? 0.32 : 0.14), lineWidth: 1)
                )
                .frame(width: size * 0.48, height: size * 0.36)
                .rotationEffect(.degrees(isLeft ? 14 : -14))
                .offset(x: isLeft ? -size * 0.02 : size * 0.02, y: -size * 0.18)

            // Silicone ear tip
            Capsule()
                .fill(Color(white: isHighlighted ? 0.11 : 0.20).opacity(isHighlighted ? 1 : 0.55))
                .overlay(
                    Capsule()
                        .stroke(Color.white.opacity(0.22), lineWidth: 0.75)
                )
                .frame(width: size * 0.22, height: size * 0.17)
                .rotationEffect(.degrees(isLeft ? -28 : 28))
                .offset(x: isLeft ? -size * 0.23 : size * 0.23, y: -size * 0.21)

            // Small vertical indicator accent on the blade stem
            Capsule()
                .fill(isHighlighted ? accentColor : Color.secondary.opacity(0.4))
                .frame(width: max(2, size * 0.032), height: size * 0.16)
                .rotationEffect(.degrees(isLeft ? -7 : 7))
                .offset(x: isLeft ? size * 0.15 : -size * 0.15, y: size * 0.16)
        }
        .frame(width: size, height: size)
        .accessibilityHidden(true)
    }
}

/// Minimal Galaxy Buds 3 FE pill-shaped charging case silhouette with translucent tinted lid.
public struct GalaxyBudsCaseView: View {
    public var isHighlighted: Bool = true
    public var isLidOpen: Bool = false
    public var accentColor: Color = BudsTheme.accentBlue
    public var width: CGFloat = 68

    public init(
        isHighlighted: Bool = true,
        isLidOpen: Bool = false,
        accentColor: Color = BudsTheme.accentBlue,
        width: CGFloat = 68
    ) {
        self.isHighlighted = isHighlighted
        self.isLidOpen = isLidOpen
        self.accentColor = accentColor
        self.width = width
    }

    public var body: some View {
        let height = width * 0.74
        ZStack {
            // Body
            RoundedRectangle(cornerRadius: width * 0.24, style: .continuous)
                .fill(
                    LinearGradient(
                        colors: isHighlighted
                            ? [Color(white: 0.28), Color(white: 0.13)]
                            : [Color(white: 0.26).opacity(0.5), Color(white: 0.14).opacity(0.4)],
                        startPoint: .top,
                        endPoint: .bottom
                    )
                )
                .overlay(
                    RoundedRectangle(cornerRadius: width * 0.24, style: .continuous)
                        .stroke(Color.white.opacity(isHighlighted ? 0.28 : 0.12), lineWidth: 1)
                )
                .frame(width: width, height: height)

            // Translucent smoked top lid window characteristic of Buds 3 series
            RoundedRectangle(cornerRadius: width * 0.20, style: .continuous)
                .fill(
                    LinearGradient(
                        colors: [
                            Color.white.opacity(isHighlighted ? 0.22 : 0.08),
                            Color.white.opacity(0.03)
                        ],
                        startPoint: .top,
                        endPoint: .bottom
                    )
                )
                .frame(width: width * 0.88, height: height * (isLidOpen ? 0.24 : 0.36))
                .offset(y: -height * (isLidOpen ? 0.36 : 0.24))

            // Seam line
            Rectangle()
                .fill(Color.black.opacity(0.5))
                .frame(width: width * 0.92, height: 1.5)
                .offset(y: -height * 0.06)

            // Status LED dot
            Circle()
                .fill(isHighlighted ? accentColor : Color.secondary.opacity(0.35))
                .frame(width: max(4, width * 0.085), height: max(4, width * 0.085))
                .shadow(color: isHighlighted ? accentColor.opacity(0.8) : .clear, radius: 4)
                .offset(y: height * 0.18)
        }
        .frame(width: width, height: height)
        .accessibilityHidden(true)
    }
}
