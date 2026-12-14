import SwiftUI

@available(iOS 26.0, *)
private func makeGlass(tint: Color?, interactive: Bool) -> Glass {
    var g = Glass.regular
    if let tint { g = g.tint(tint) }
    if interactive { g = g.interactive() }
    return g
}

extension View {
    /// Liquid Glass yüzey (iOS 26+); eski sürümlerde bulanık malzeme.
    @ViewBuilder
    func glass<S: Shape>(in shape: S, tint: Color? = nil, interactive: Bool = false) -> some View {
        if #available(iOS 26.0, *) {
            self.glassEffect(makeGlass(tint: tint, interactive: interactive), in: shape)
                .contentShape(shape)
        } else {
            self
                .background {
                    ZStack {
                        shape.fill(.ultraThinMaterial)
                        if let tint { shape.fill(tint.opacity(0.85)) }
                    }
                }
                .overlay(shape.stroke(Color.white.opacity(0.28), lineWidth: 1))
                .shadow(color: .black.opacity(0.12), radius: 16, y: 8)
                .contentShape(shape)
        }
    }

    func glassCard(_ radius: CGFloat = 30) -> some View {
        glass(in: RoundedRectangle(cornerRadius: radius, style: .continuous))
    }

    func glassCapsule(tint: Color? = nil, interactive: Bool = false) -> some View {
        glass(in: Capsule(), tint: tint, interactive: interactive)
    }
}

/// Birden çok cam yüzeyi birlikte işleyen kap (iOS 26+).
struct GlassGroup<Content: View>: View {
    var spacing: CGFloat = 16
    @ViewBuilder var content: () -> Content
    var body: some View {
        if #available(iOS 26.0, *) {
            GlassEffectContainer(spacing: spacing) { content() }
        } else {
            content()
        }
    }
}

/// Vurgu renkli, belirgin düğme.
struct TintButtonStyle: ButtonStyle {
    let color: Color
    var big = false
    var expand = false
    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .font(.system(size: big ? 17 : 15, weight: .semibold))
            .foregroundStyle(.white)
            .padding(.horizontal, big ? 28 : 20)
            .frame(height: big ? 54 : 46)
            .frame(maxWidth: expand ? .infinity : nil)
            .glassCapsule(tint: color, interactive: true)
            .contentShape(Capsule())
            .opacity(configuration.isPressed ? 0.75 : 1)
    }
}

/// Nötr cam düğme.
struct GlassButtonStyle: ButtonStyle {
    let ink: Color
    var big = false
    var expand = false
    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .font(.system(size: big ? 17 : 15, weight: .medium))
            .foregroundStyle(ink)
            .padding(.horizontal, big ? 24 : 18)
            .frame(height: big ? 54 : 46)
            .frame(maxWidth: expand ? .infinity : nil)
            .glassCapsule(interactive: true)
            .contentShape(Capsule())
            .opacity(configuration.isPressed ? 0.75 : 1)
    }
}

/// Düz düğme: etiketin bütün alanı dokunulabilir (yalnızca yazının üstü değil).
struct HitButtonStyle: ButtonStyle {
    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .contentShape(Rectangle())
            .opacity(configuration.isPressed ? 0.7 : 1)
    }
}

extension ButtonStyle where Self == HitButtonStyle {
    static var hit: HitButtonStyle { HitButtonStyle() }
}

/// Yuvarlak cam simge düğmesi.
struct IconGlassButton: View {
    let icon: String
    let label: String
    let ink: Color
    var size: CGFloat = 48
    let action: () -> Void
    var body: some View {
        Button(action: action) {
            Image(systemName: icon)
                .font(.system(size: size * 0.4, weight: .medium))
                .foregroundStyle(ink)
                .frame(width: size, height: size)
                .glass(in: Circle(), interactive: true)
                .contentShape(Circle())
        }
        .buttonStyle(.hit)
        .accessibilityLabel(label)
    }
}

/// Satır sonunda alt satıra geçen yerleşim.
struct FlowLayout: Layout {
    var spacing: CGFloat = 6
    var lineSpacing: CGFloat = 6

    func sizeThatFits(proposal: ProposedViewSize, subviews: Subviews, cache: inout ()) -> CGSize {
        arrange(proposal.width ?? .infinity, subviews).size
    }

    func placeSubviews(in bounds: CGRect, proposal: ProposedViewSize, subviews: Subviews, cache: inout ()) {
        let r = arrange(bounds.width, subviews)
        for (i, p) in r.points.enumerated() {
            subviews[i].place(at: CGPoint(x: bounds.minX + p.x, y: bounds.minY + p.y), anchor: .topLeading, proposal: .unspecified)
        }
    }

    private func arrange(_ maxW: CGFloat, _ subviews: Subviews) -> (size: CGSize, points: [CGPoint]) {
        var pts: [CGPoint] = []
        var x: CGFloat = 0, y: CGFloat = 0, rowH: CGFloat = 0, w: CGFloat = 0
        for sv in subviews {
            let sz = sv.sizeThatFits(.unspecified)
            if x > 0 && x + sz.width > maxW {
                x = 0
                y += rowH + lineSpacing
                rowH = 0
            }
            pts.append(CGPoint(x: x, y: y))
            x += sz.width + spacing
            rowH = max(rowH, sz.height)
            w = max(w, x - spacing)
        }
        return (CGSize(width: w, height: y + rowH), pts)
    }
}
