import PencilKit
import SwiftUI

enum WriteMode: String, CaseIterable, Identifiable {
    case watch = "İzle", guided = "Kılavuzlu", free = "Serbest"
    var id: String { rawValue }
}

/// Yazma alanının durumu: kabul edilen çizgiler, hatalar, ipucu.
final class PadModel: ObservableObject {
    @Published var accepted = 0
    @Published var mistakes = 0
    @Published var miss: String? = nil
    @Published var hint = false
    @Published var complete = false
    private(set) var shapes: [StrokeShape] = []
    weak var canvas: PKCanvasView?
    /// Kabul edilen çizginin en az kalınlığı (nokta).
    var minWidth: CGFloat = 20
    private var busy = false

    var total: Int { shapes.count }

    func load(_ c: String) {
        shapes = Db.shapes(c)
        clear()
    }

    func clear() {
        accepted = 0
        mistakes = 0
        miss = nil
        hint = false
        complete = false
        setStrokes([])
    }

    func undo() {
        guard accepted > 0 else { return }
        accepted -= 1
        complete = false
        miss = nil
        trim()
    }

    func showHint() {
        if !hint { mistakes += 1 } // ipucu bir hata sayılır
        hint = true
    }

    private func trim() {
        guard let cv = canvas else { return }
        setStrokes(Array(cv.drawing.strokes.prefix(accepted)))
    }

    private func setStrokes(_ strokes: [PKStroke]) {
        guard let cv = canvas else { return }
        busy = true
        cv.drawing = PKDrawing(strokes: strokes)
        busy = false
    }

    private func thicken(_ stroke: PKStroke) -> PKStroke {
        let path = stroke.path
        let target = minWidth
        let pts = path.map { p -> PKStrokePoint in
            let w = max(p.size.width, target * 0.7 + p.size.width * 0.3)
            return PKStrokePoint(location: p.location, timeOffset: p.timeOffset, size: CGSize(width: w, height: w),
                                 opacity: p.opacity, force: p.force, azimuth: p.azimuth, altitude: p.altitude)
        }
        return PKStroke(ink: stroke.ink, path: PKStrokePath(controlPoints: pts, creationDate: path.creationDate), transform: stroke.transform, mask: stroke.mask)
    }

    /// PencilKit yeni bir çizgi eklediğinde: sırası, yönü ve biçimi denetlenir.
    func handle(_ cv: PKCanvasView) {
        guard !busy else { return }
        let strokes = cv.drawing.strokes
        guard strokes.count > accepted, let last = strokes.last else { return }
        if accepted >= shapes.count {
            trim()
            return
        }
        let k = 109 / max(cv.bounds.width, 1)
        var pts: [CGPoint] = []
        for pt in last.path.interpolatedPoints(by: .distance(3)) {
            let l = pt.location.applying(last.transform)
            pts.append(CGPoint(x: l.x * k, y: l.y * k))
        }
        let issue = judgeStroke(pts, shapes[accepted])
        if issue == .none {
            accepted += 1
            miss = nil
            hint = false
            // Hafif basılan kalem çizgisi ince kalmasın: kabul edilen çizgi kalınlaştırılır.
            setStrokes(Array(strokes.prefix(accepted - 1)) + [thicken(last)])
            if accepted == shapes.count { complete = true }
        } else {
            mistakes += 1
            switch issue {
            case .direction: miss = "Yön ters"
            case .position: miss = "Başlangıç ya da bitiş yeri farklı"
            default: miss = "Biçim farklı"
            }
            trim()
        }
    }
}

/// PencilKit tuvali: Apple Pencil basıncı ve düşük gecikme.
struct PencilCanvas: UIViewRepresentable {
    let pad: PadModel
    let ink: UIColor
    let width: CGFloat

    func makeCoordinator() -> Coordinator { Coordinator(pad) }

    func makeUIView(context: Context) -> PKCanvasView {
        let cv = PKCanvasView()
        cv.backgroundColor = .clear
        cv.isOpaque = false
        cv.drawingPolicy = .anyInput
        cv.isScrollEnabled = false
        cv.overrideUserInterfaceStyle = .light
        cv.delegate = context.coordinator
        cv.tool = PencilCanvas.tool(ink, width)
        pad.canvas = cv
        pad.minWidth = width
        return cv
    }

    func updateUIView(_ cv: PKCanvasView, context: Context) {
        cv.tool = PencilCanvas.tool(ink, width)
        pad.canvas = cv
        pad.minWidth = width
    }

    /// Kalem genişliği aracın sınırını aşarsa daha geniş çizebilen mürekkebe geçilir.
    static func tool(_ ink: UIColor, _ width: CGFloat) -> PKInkingTool {
        for type in [PKInkingTool.InkType.pen, .fountainPen, .monoline] where type.validWidthRange.upperBound >= width {
            return PKInkingTool(type, color: ink, width: width)
        }
        return PKInkingTool(.pen, color: ink, width: PKInkingTool.InkType.pen.validWidthRange.upperBound)
    }

    final class Coordinator: NSObject, PKCanvasViewDelegate {
        let pad: PadModel
        init(_ pad: PadModel) { self.pad = pad }
        func canvasViewDrawingDidChange(_ canvasView: PKCanvasView) {
            let pad = self.pad
            DispatchQueue.main.async { pad.handle(canvasView) }
        }
    }
}

/// Yazma kâğıdı: kılavuz çizgiler, sıradaki çizgi ipucu ve kalem tuvali.
struct WritingPad: View {
    @EnvironmentObject var store: Store
    @ObservedObject var pad: PadModel
    let char: String
    let mode: WriteMode
    var playKey = 0

    var body: some View {
        let th = store.theme
        let shapes = Db.shapes(char)
        GeometryReader { geo in
            let side = min(geo.size.width, geo.size.height)
            let k = side / 109
            ZStack {
                RoundedRectangle(cornerRadius: 28, style: .continuous).fill(th.paper)
                Path { p in
                    p.move(to: CGPoint(x: side / 2, y: 20)); p.addLine(to: CGPoint(x: side / 2, y: side - 20))
                    p.move(to: CGPoint(x: 20, y: side / 2)); p.addLine(to: CGPoint(x: side - 20, y: side / 2))
                }
                .stroke(th.line, style: StrokeStyle(lineWidth: 1, dash: [5, 5]))
                if mode == .watch {
                    StrokeView(char: char, numbers: true, playKey: playKey, lineWidth: 5)
                } else {
                    if mode == .guided {
                        StrokesShape(shapes: shapes, t: 1000)
                            .stroke(th.line.opacity(0.55), style: StrokeStyle(lineWidth: 7 * k, lineCap: .round, lineJoin: .round))
                    }
                    if pad.accepted < shapes.count && (mode == .guided || pad.hint) {
                        let next = shapes[pad.accepted]
                        StrokesShape(shapes: [next], t: 1000)
                            .stroke(th.accent, style: StrokeStyle(lineWidth: pad.hint ? 2.4 * k : 1.2 * k, lineCap: .round, dash: pad.hint ? [] : [2.6 * k, 2.6 * k]))
                        if let s = next.points.first {
                            Circle().fill(th.accent).frame(width: 5 * k, height: 5 * k).position(x: s.x * k, y: s.y * k)
                            Circle().stroke(th.accent.opacity(0.5), lineWidth: 1.5).frame(width: 11 * k, height: 11 * k).position(x: s.x * k, y: s.y * k)
                        }
                    }
                    PencilCanvas(pad: pad, ink: UIColor(th.ink), width: side * [0.034, 0.048, 0.064][min(max(store.s.penSize, 0), 2)])
                        .accessibilityLabel("Yazma alanı. \(shapes.count) çizgiden \(pad.accepted) yazıldı")
                }
            }
            .frame(width: side, height: side)
            .clipShape(RoundedRectangle(cornerRadius: 28, style: .continuous))
            .overlay(RoundedRectangle(cornerRadius: 28, style: .continuous).stroke(th.line, lineWidth: 1))
            .shadow(color: .black.opacity(0.14), radius: 24, y: 14)
            .frame(maxWidth: .infinity, maxHeight: .infinity)
        }
        .aspectRatio(1, contentMode: .fit)
    }
}

/// Çizgi ilerlemesi ve hata mesajı.
struct PadStatus: View {
    @EnvironmentObject var store: Store
    @ObservedObject var pad: PadModel
    var body: some View {
        let th = store.theme
        HStack(spacing: 5) {
            ForEach(0..<max(pad.total, 1), id: \.self) { i in
                Capsule()
                    .fill(i < pad.accepted ? th.ink : (i == pad.accepted ? th.accent : th.ink.opacity(0.15)))
                    .frame(width: pad.total > 12 ? 10 : 22, height: 5)
            }
        }
        .accessibilityElement()
        .accessibilityLabel("\(pad.total) çizgiden \(pad.accepted) yazıldı")
    }
}
