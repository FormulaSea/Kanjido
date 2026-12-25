import SwiftUI

/// Uygulamanın tek hareket dili (Android'deki motion.dart ile aynı süreler).
enum Motion {
    static let normal = Animation.easeOut(duration: 0.28)
    static let quick = Animation.easeOut(duration: 0.2)
    static let slide = Animation.snappy(duration: 0.3)
}

/// İçeriği belirirken hafifçe kaydırarak getirir. "Hareketi Azalt" açıksa yalnızca belirir.
private struct Enter: ViewModifier {
    @Environment(\.accessibilityReduceMotion) private var reduce
    let x: CGFloat
    let y: CGFloat
    @State private var shown = false
    func body(content: Content) -> some View {
        content
            .opacity(shown ? 1 : 0)
            .offset(x: shown || reduce ? 0 : x, y: shown || reduce ? 0 : y)
            .onAppear { withAnimation(Motion.normal) { shown = true } }
    }
}

extension View {
    /// `id` değişince içerik yeni gelmiş sayılır ve girişi canlanır.
    func enter<ID: Hashable>(_ id: ID, x: CGFloat = 0, y: CGFloat = 14) -> some View {
        modifier(Enter(x: x, y: y)).id(id)
    }
}
