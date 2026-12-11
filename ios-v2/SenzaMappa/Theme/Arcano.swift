import SwiftUI

/// I personaggi-blob delle tavole (abbozzi vettoriali, da sostituire con le illustrazioni vere).
/// Disegnati nello stesso sistema di coordinate dell'SVG: viewBox -12 -12 244 214.
struct Arcano: View {
    enum Cappello { case nessuno, cappuccio, berretto, bombetta, fascia }
    enum Occhi { case tondi, mezzaluna, grandi, benda }
    enum Bocca { case sorriso, ghigno, piatta }

    var corpo: Color
    var cappello: Cappello = .nessuno
    var occhi: Occhi = .tondi
    var bocca: Bocca = .sorriso
    var cappelloColore: Color? = nil
    /// Bordo bianco da adesivo intorno alla sagoma.
    var adesivo = true

    static let viewBox = CGRect(x: -12, y: -12, width: 244, height: 214)

    var body: some View {
        Canvas { ctx, size in
            let s = min(size.width / Self.viewBox.width, size.height / Self.viewBox.height)
            let dx = (size.width - Self.viewBox.width * s) / 2 - Self.viewBox.minX * s
            let dy = (size.height - Self.viewBox.height * s) / 2 - Self.viewBox.minY * s
            ctx.translateBy(x: dx, y: dy)
            ctx.scaleBy(x: s, y: s)
            draw(&ctx)
        }
        .aspectRatio(Self.viewBox.width / Self.viewBox.height, contentMode: .fit)
        .accessibilityHidden(true)
    }

    private var ink: Color { Palette.inchiostro }

    private func draw(_ ctx: inout GraphicsContext) {
        let round = StrokeStyle(lineWidth: 5, lineCap: .round, lineJoin: .round)
        let corpoPath = Self.corpoPath()
        let hat = hatShapes()

        // contorno bianco da adesivo
        if adesivo {
            ctx.stroke(corpoPath, with: .color(.white), style: StrokeStyle(lineWidth: 22, lineJoin: .round))
            ctx.fill(corpoPath, with: .color(.white))
            for (p, _) in hat.filter({ $0.1 != nil }) {
                ctx.stroke(p, with: .color(.white), style: StrokeStyle(lineWidth: 18, lineJoin: .round))
                ctx.fill(p, with: .color(.white))
            }
        }

        ctx.fill(corpoPath, with: .color(corpo))
        ctx.stroke(corpoPath, with: .color(ink), style: round)

        for (p, fill) in hat {
            if let fill {
                ctx.fill(p, with: .color(fill))
                ctx.stroke(p, with: .color(ink), style: round)
            } else {
                // la fascia ha una riga colorata senza riempimento
                ctx.stroke(p, with: .color(Palette.corallo), style: StrokeStyle(lineWidth: 6))
            }
        }

        switch occhi {
        case .tondi:
            ctx.fill(circle(92, 108, 18), with: .color(.white))
            ctx.fill(circle(140, 108, 18), with: .color(.white))
            ctx.fill(circle(100, 112, 9), with: .color(ink))
            ctx.fill(circle(148, 112, 9), with: .color(ink))
        case .grandi:
            ctx.fill(circle(88, 106, 20), with: .color(.white))
            ctx.fill(circle(138, 106, 20), with: .color(.white))
            ctx.fill(circle(92, 108, 10), with: .color(ink))
            ctx.fill(circle(142, 108, 10), with: .color(ink))
        case .mezzaluna:
            ctx.fill(halfDisc(90, 112, 20), with: .color(.white))
            ctx.fill(halfDisc(138, 112, 20), with: .color(.white))
            ctx.fill(halfDisc(90, 112, 10), with: .color(ink))
            ctx.fill(halfDisc(138, 112, 10), with: .color(ink))
        case .benda:
            ctx.fill(Path(roundedRect: CGRect(x: 40, y: 94, width: 142, height: 24), cornerRadius: 12), with: .color(ink))
        }

        switch bocca {
        case .sorriso:
            var p = Path()
            p.move(to: CGPoint(x: 98, y: 140))
            p.addQuadCurve(to: CGPoint(x: 138, y: 140), control: CGPoint(x: 118, y: 152))
            ctx.stroke(p, with: .color(ink), style: StrokeStyle(lineWidth: 6, lineCap: .round))
        case .ghigno:
            var p = Path()
            p.move(to: CGPoint(x: 92, y: 128))
            p.addQuadCurve(to: CGPoint(x: 136, y: 128), control: CGPoint(x: 114, y: 160))
            p.closeSubpath()
            ctx.fill(p, with: .color(ink))
            ctx.fill(Path(CGRect(x: 104, y: 128, width: 9, height: 9)), with: .color(.white))
            ctx.fill(Path(CGRect(x: 116, y: 128, width: 9, height: 9)), with: .color(.white))
        case .piatta:
            ctx.fill(Path(roundedRect: CGRect(x: 100, y: 138, width: 26, height: 12), cornerRadius: 6), with: .color(ink))
        }
    }

    static func corpoPath() -> Path {
        var p = Path()
        p.move(to: CGPoint(x: 24, y: 168))
        p.addCurve(to: CGPoint(x: 110, y: 24), control1: CGPoint(x: 8, y: 96), control2: CGPoint(x: 44, y: 26))
        p.addCurve(to: CGPoint(x: 196, y: 168), control1: CGPoint(x: 176, y: 22), control2: CGPoint(x: 212, y: 92))
        p.addQuadCurve(to: CGPoint(x: 24, y: 168), control: CGPoint(x: 110, y: 186))
        p.closeSubpath()
        return p
    }

    /// Pezzi del cappello con il loro colore (nil = solo tratto colorato).
    private func hatShapes() -> [(Path, Color?)] {
        switch cappello {
        case .nessuno:
            return []
        case .cappuccio:
            var cono = Path()
            cono.move(to: CGPoint(x: 50, y: 58))
            cono.addQuadCurve(to: CGPoint(x: 170, y: 58), control: CGPoint(x: 110, y: -6))
            cono.closeSubpath()
            return [(cono, cappelloColore ?? Palette.viola), (circle(110, 16, 12), Palette.crema)]
        case .berretto:
            var cupola = Path()
            cupola.move(to: CGPoint(x: 48, y: 62))
            cupola.addQuadCurve(to: CGPoint(x: 172, y: 62), control: CGPoint(x: 110, y: 0))
            cupola.closeSubpath()
            var visiera = Path()
            visiera.move(to: CGPoint(x: 150, y: 58))
            visiera.addQuadCurve(to: CGPoint(x: 204, y: 70), control: CGPoint(x: 196, y: 56))
            visiera.addLine(to: CGPoint(x: 150, y: 70))
            visiera.closeSubpath()
            let c = cappelloColore ?? Palette.corallo
            return [(cupola, c), (visiera, c)]
        case .bombetta:
            let tesa = Path(ellipseIn: CGRect(x: 38, y: 44, width: 144, height: 24))
            var cupola = Path()
            cupola.move(to: CGPoint(x: 66, y: 56))
            cupola.addQuadCurve(to: CGPoint(x: 110, y: 8), control: CGPoint(x: 66, y: 8))
            cupola.addQuadCurve(to: CGPoint(x: 154, y: 56), control: CGPoint(x: 154, y: 8))
            cupola.closeSubpath()
            let c = cappelloColore ?? Palette.inchiostro
            return [(tesa, c), (cupola, c)]
        case .fascia:
            var fascia = Path()
            fascia.move(to: CGPoint(x: 30, y: 92))
            fascia.addQuadCurve(to: CGPoint(x: 190, y: 92), control: CGPoint(x: 110, y: 70))
            fascia.addLine(to: CGPoint(x: 192, y: 108))
            fascia.addQuadCurve(to: CGPoint(x: 28, y: 108), control: CGPoint(x: 110, y: 86))
            fascia.closeSubpath()
            var riga = Path()
            riga.move(to: CGPoint(x: 29, y: 100))
            riga.addQuadCurve(to: CGPoint(x: 191, y: 100), control: CGPoint(x: 110, y: 78))
            return [(fascia, cappelloColore ?? Palette.crema), (riga, nil)]
        }
    }

    private func circle(_ x: CGFloat, _ y: CGFloat, _ r: CGFloat) -> Path {
        Path(ellipseIn: CGRect(x: x - r, y: y - r, width: r * 2, height: r * 2))
    }

    /// Mezzo disco con la parte piatta in basso (occhi "a mezzaluna").
    private func halfDisc(_ cx: CGFloat, _ cy: CGFloat, _ r: CGFloat) -> Path {
        var p = Path()
        p.addArc(center: CGPoint(x: cx, y: cy), radius: r, startAngle: .degrees(180), endAngle: .degrees(0), clockwise: false)
        p.closeSubpath()
        return p
    }
}

// MARK: - La banda

extension Arcano {
    /// Il Viandante, la mascotte: corallo con cappuccio viola.
    static func viandante(occhi: Occhi = .mezzaluna, bocca: Bocca = .ghigno, corpo: Color = Palette.corallo) -> Arcano {
        Arcano(corpo: corpo, cappello: .cappuccio, occhi: occhi, bocca: bocca)
    }
    /// L'Oste: berretto con visiera.
    static func oste(corpo: Color = Palette.rosa, occhi: Occhi = .mezzaluna, bocca: Bocca = .ghigno) -> Arcano {
        Arcano(corpo: corpo, cappello: .berretto, occhi: occhi, bocca: bocca)
    }
    /// Il Passante: bombetta nera.
    static func passante(corpo: Color = Palette.senape, occhi: Occhi = .tondi) -> Arcano {
        Arcano(corpo: corpo, cappello: .bombetta, occhi: occhi, bocca: .sorriso)
    }
    /// La Corridora: fascia in testa.
    static func corridora(corpo: Color = Palette.lilla, occhi: Occhi = .tondi) -> Arcano {
        Arcano(corpo: corpo, cappello: .fascia, occhi: occhi, bocca: .sorriso)
    }
}

// MARK: - Stella (starburst con scritta)

struct Starburst: Shape {
    var points = 14
    func path(in rect: CGRect) -> Path {
        let c = CGPoint(x: rect.midX, y: rect.midY)
        let outer = min(rect.width, rect.height) / 2
        let inner = outer * 0.8
        var p = Path()
        for i in 0..<(points * 2) {
            let r = i.isMultiple(of: 2) ? outer : inner
            let a = Double(i) * .pi / Double(points)
            let pt = CGPoint(x: c.x + r * CGFloat(cos(a)), y: c.y + r * CGFloat(sin(a)))
            if i == 0 { p.move(to: pt) } else { p.addLine(to: pt) }
        }
        p.closeSubpath()
        return p
    }
}

struct Stella: View {
    let text: String
    var fill: Color
    var size: CGFloat = 100
    var fontSize: CGFloat = 17
    var angle: Double = -12

    var body: some View {
        ZStack {
            Starburst().fill(fill)
            Titolo(text, size: fontSize, align: .center)
                .foregroundStyle(Palette.inchiostro)
                .padding(size * 0.12)
        }
        .frame(width: size, height: size)
        .rotationEffect(.degrees(angle))
    }
}

/// Adesivo a pillola inclinato con bordo bianco ("Checkpoint +2", "Sosta").
struct Adesivo: View {
    let text: String
    var fill: Color
    var angle: Double = -8

    var body: some View {
        Text(text.uppercased())
            .font(Rubik.black.size(22))
            .foregroundStyle(Palette.inchiostro)
            .padding(.vertical, 12)
            .padding(.horizontal, 20)
            .background(Capsule().fill(fill))
            .overlay(Capsule().strokeBorder(.white, lineWidth: 5).padding(-5))
            .rotationEffect(.degrees(angle))
    }
}

#Preview {
    VStack {
        HStack {
            Arcano.viandante().frame(width: 120)
            Arcano.oste().frame(width: 120)
        }
        HStack {
            Arcano.passante().frame(width: 120)
            Arcano.corridora().frame(width: 120)
        }
        Stella(text: "Zero\nGPS", fill: Palette.corallo)
        Adesivo(text: "Checkpoint +2", fill: Palette.acido)
    }
    .padding()
    .background(Palette.crema)
}
