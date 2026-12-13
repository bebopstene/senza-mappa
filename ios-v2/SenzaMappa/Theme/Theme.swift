import SwiftUI
import UIKit

// Direzione visiva v2 "Arcani di strada": colori pieni, tutto tondo, font unico Rubik.
// Valori presi dalle tavole approvate (pagine Onboarding e Flusso Avvio).

extension Color {
    init(hex: UInt32) {
        self.init(
            .sRGB,
            red: Double((hex >> 16) & 0xFF) / 255,
            green: Double((hex >> 8) & 0xFF) / 255,
            blue: Double(hex & 0xFF) / 255,
            opacity: 1
        )
    }
}

enum Palette {
    // testo nero
    static let corallo = Color(hex: 0xFF6B57)
    static let lilla = Color(hex: 0xB79CF2)
    static let senape = Color(hex: 0xE0B422)
    static let rosa = Color(hex: 0xF78FB3)
    static let acido = Color(hex: 0xC6F432)
    // testo crema
    static let blu = Color(hex: 0x2F4FE0)
    static let verde = Color(hex: 0x1A6B3C)
    // base
    static let crema = Color(hex: 0xF4ECDD)
    static let inchiostro = Color(hex: 0x141414)
    static let viola = Color(hex: 0x8E6CF5)
    static let grigio = Color(hex: 0x5E5A52)
}

enum Rubik: String {
    case medium = "Rubik-Medium"
    case semibold = "Rubik-SemiBold"
    case bold = "Rubik-Bold"
    case extrabold = "Rubik-ExtraBold"
    case black = "Rubik-Black"

    func size(_ s: CGFloat) -> Font { .custom(rawValue, fixedSize: s) }
}

// MARK: - Testi

/// Titolo enorme, maiuscolo, interlinea stretta (classe .t delle tavole).
struct Titolo: View {
    let text: String
    var size: CGFloat = 54
    var align: TextAlignment = .leading

    init(_ text: String, size: CGFloat = 54, align: TextAlignment = .leading) {
        self.text = text
        self.size = size
        self.align = align
    }

    // SwiftUI non accetta interlinea negativa: ogni riga ("\n") è un Text a sé,
    // impilato con spaziatura negativa per arrivare all'interlinea 0,9 delle tavole.
    var body: some View {
        VStack(alignment: align == .center ? .center : .leading, spacing: -0.26 * size) {
            ForEach(Array(text.uppercased().components(separatedBy: "\n").enumerated()), id: \.offset) { _, line in
                Text(line)
                    .font(Rubik.black.size(size))
                    .tracking(-0.02 * size)
                    .multilineTextAlignment(align)
                    .minimumScaleFactor(0.6)
                    .lineLimit(1)
            }
        }
        .frame(maxWidth: .infinity, alignment: align == .center ? .center : .leading)
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(text.replacingOccurrences(of: "\n", with: " "))
        .accessibilityAddTraits(.isHeader)
    }
}

/// Occhiello piccolo maiuscolo spaziato (classe .k).
struct Occhiello: View {
    let text: String
    init(_ text: String) { self.text = text }
    var body: some View {
        Text(text.uppercased())
            .font(Rubik.bold.size(13))
            .tracking(1.6)
    }
}

/// Testo di paragrafo (classe .p).
struct Paragrafo: View {
    let text: String
    var size: CGFloat = 17
    var weight: Rubik = .medium
    var align: TextAlignment = .leading

    init(_ text: String, size: CGFloat = 17, weight: Rubik = .medium, align: TextAlignment = .leading) {
        self.text = text
        self.size = size
        self.weight = weight
        self.align = align
    }

    var body: some View {
        Text(text)
            .font(weight.size(size))
            .lineSpacing(size * 0.3)
            .multilineTextAlignment(align)
            .fixedSize(horizontal: false, vertical: true)
            .frame(maxWidth: .infinity, alignment: align == .center ? .center : .leading)
    }
}

// MARK: - Pulsanti

/// Pulsante principale a pillola alto 68 (classe .b).
struct BigButtonStyle: ButtonStyle {
    var fill: Color = Palette.inchiostro
    var ink: Color = Palette.crema
    var height: CGFloat = 68
    var fontSize: CGFloat = 22
    var uppercase = true
    var outline: Color? = nil

    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .font(Rubik.extrabold.size(fontSize))
            .textCase(uppercase ? .uppercase : nil)
            .tracking(uppercase ? 0.4 : 0)
            .foregroundStyle(ink)
            .frame(maxWidth: .infinity)
            .frame(height: height)
            .background(Capsule().fill(fill))
            .overlay {
                if let outline { Capsule().strokeBorder(outline, lineWidth: 3) }
            }
            .contentShape(Capsule())
            .scaleEffect(configuration.isPressed ? 0.97 : 1)
            .animation(.spring(response: 0.25, dampingFraction: 0.6), value: configuration.isPressed)
    }
}

/// Pillola secondaria (classe .pill).
struct PillStyle: ButtonStyle {
    var fill: Color = Palette.crema
    var ink: Color = Palette.inchiostro
    var fullWidth = false

    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .font(Rubik.bold.size(17))
            .foregroundStyle(ink)
            .padding(.vertical, 12)
            .padding(.horizontal, 18)
            .frame(maxWidth: fullWidth ? .infinity : nil, minHeight: 46)
            .background(Capsule().fill(fill))
            .contentShape(Capsule())
            .scaleEffect(configuration.isPressed ? 0.96 : 1)
            .animation(.spring(response: 0.25, dampingFraction: 0.6), value: configuration.isPressed)
    }
}

/// Link testuale sotto il pulsante principale ("Ho già un account", "Non ora").
struct TextLinkStyle: ButtonStyle {
    var ink: Color = Palette.inchiostro
    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .font(Rubik.bold.size(18))
            .foregroundStyle(ink)
            .padding(.vertical, 6)
            .frame(minHeight: 44)
            .opacity(configuration.isPressed ? 0.6 : 1)
    }
}

/// Selettore a due voci dentro una capsula (Solo io / Con amici, Da qui / Scegli).
struct Segmented<T: Hashable>: View {
    let options: [(T, String)]
    @Binding var selection: T
    var track: Color = Palette.inchiostro.opacity(0.12)
    var activeFill: Color = Palette.inchiostro
    var activeInk: Color = Palette.crema
    var ink: Color = Palette.inchiostro

    var body: some View {
        HStack(spacing: 6) {
            ForEach(options.indices, id: \.self) { i in
                let value = options[i].0
                Button(options[i].1) {
                    withAnimation(.spring(response: 0.3, dampingFraction: 0.8)) { selection = value }
                }
                .buttonStyle(PillStyle(
                    fill: selection == value ? activeFill : .clear,
                    ink: selection == value ? activeInk : ink,
                    fullWidth: true
                ))
                .accessibilityAddTraits(selection == value ? .isSelected : [])
            }
        }
        .padding(6)
        .background(Capsule().fill(track))
    }
}

// MARK: - Sfondo e schermo

/// Grana della carta: puntini fitti come nelle tavole.
/// Un solo tassello 6×6 disegnato una volta e ripetuto: prima erano ~11.000 puntini ridisegnati
/// a ogni transizione, ed era la causa principale degli scatti.
struct Grain: View {
    private static let tassello: UIImage = {
        let lato: CGFloat = 6
        return UIGraphicsImageRenderer(size: CGSize(width: lato, height: lato)).image { ctx in
            UIColor(Palette.inchiostro.opacity(0.08)).setFill()
            ctx.cgContext.fillEllipse(in: CGRect(x: 0, y: 0, width: 1.6, height: 1.6))
        }
    }()

    var body: some View {
        Image(uiImage: Self.tassello)
            .resizable(resizingMode: .tile)
            .allowsHitTesting(false)
            .accessibilityHidden(true)
    }
}

/// Contenitore di ogni schermata: colore pieno a tutto schermo, margini delle tavole.
struct Screen<Content: View>: View {
    var bg: Color
    var ink: Color = Palette.inchiostro
    var grain = false
    var spacing: CGFloat = 16
    @ViewBuilder var content: () -> Content

    var body: some View {
        ZStack {
            bg.ignoresSafeArea()
            if grain { Grain().ignoresSafeArea() }
            VStack(spacing: spacing) {
                content()
            }
            .padding(.horizontal, 22)
            .padding(.top, 12)
            .padding(.bottom, 8)
            .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .top)
        }
        .foregroundStyle(ink)
    }
}

/// Puntini della paginazione delle slide.
struct PageDots: View {
    let count: Int
    let current: Int
    var ink: Color = Palette.inchiostro

    var body: some View {
        HStack(spacing: 8) {
            ForEach(0..<count, id: \.self) { i in
                Capsule()
                    .fill(i == current ? ink : ink.opacity(0.25))
                    .frame(width: i == current ? 28 : 10, height: 10)
            }
        }
        .animation(.spring(response: 0.3, dampingFraction: 0.8), value: current)
        .accessibilityElement()
        .accessibilityLabel("Pagina \(current + 1) di \(count)")
    }
}

/// Riga in alto dei passi del nuovo giro: indietro + occhiello.
struct StepHeader: View {
    let label: String
    var ink: Color = Palette.inchiostro
    var onBack: (() -> Void)?

    var body: some View {
        HStack(spacing: 10) {
            if let onBack {
                Button(action: onBack) {
                    Image(systemName: "chevron.left")
                        .font(.system(size: 17, weight: .heavy))
                        .frame(width: 44, height: 44)
                        .background(Circle().fill(ink.opacity(0.12)))
                }
                .accessibilityLabel("Indietro")
            }
            Occhiello(label)
            Spacer()
        }
        .foregroundStyle(ink)
        .frame(height: 44)
    }
}
