import SwiftUI
import UIKit

/// Benvenuto → 3 slide su come si gioca → login con spunta 18+.
struct OnboardingFlow: View {
    var fatto: () -> Void

    enum Passo { case benvenuto, slide, login }
    @State private var passo: Passo = .benvenuto
    @State private var slide = 0

    var body: some View {
        ZStack {
            switch passo {
            case .benvenuto:
                BenvenutoView(
                    inizia: { vai(.slide) },
                    hoUnAccount: { vai(.login) }
                )
                .transition(.opacity)
            case .slide:
                SlideView(pagina: $slide, fine: { vai(.login) })
                    .transition(.move(edge: .trailing))
            case .login:
                LoginView(entra: fatto)
                    .transition(.move(edge: .trailing))
            }
        }
    }

    private func vai(_ p: Passo) {
        withAnimation(.spring(response: 0.45, dampingFraction: 0.9)) { passo = p }
    }
}

// MARK: - 1 · Benvenuto

struct BenvenutoView: View {
    var inizia: () -> Void
    var hoUnAccount: () -> Void

    var body: some View {
        Screen(bg: Palette.senape, grain: true, spacing: 14) {
            Occhiello("Esplora la città a piedi · 18+")
                .frame(maxWidth: .infinity)
                .padding(.top, 8)
            Spacer(minLength: 0)
            Titolo("Senza\nMappa", size: 92, align: .center)
            ZStack(alignment: .bottom) {
                HStack(alignment: .bottom, spacing: 0) {
                    Arcano.corridora()
                        .frame(width: 110)
                        .rotationEffect(.degrees(-8))
                    Arcano.viandante()
                        .frame(width: 150)
                        .padding(.bottom, 30)
                    Arcano.oste(corpo: Palette.verde, occhi: .grandi, bocca: .piatta)
                        .frame(width: 110)
                        .rotationEffect(.degrees(8))
                }
                .frame(maxWidth: .infinity)
                Stella(text: "Zero\nGPS", fill: Palette.corallo, size: 96, angle: 14)
                    .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topTrailing)
                    .offset(y: -6)
            }
            .frame(height: 230)
            .accessibilityElement()
            .accessibilityLabel("La banda di Senza Mappa")
            Paragrafo("Spegni il navigatore. Perditi con gli amici. Alla fine scopri dove sei passato.",
                      size: 19, weight: .semibold, align: .center)
            Spacer(minLength: 0)
            Button("Inizia", action: inizia)
                .buttonStyle(BigButtonStyle(fill: Palette.inchiostro, ink: Palette.senape))
            Button("Ho già un account", action: hoUnAccount)
                .buttonStyle(TextLinkStyle())
        }
    }
}

// MARK: - 2-4 · Come si gioca

struct SlideView: View {
    @Binding var pagina: Int
    var fine: () -> Void

    private struct Contenuto {
        let titolo: String
        let testo: String
        let bg: Color
        let ink: Color
        let bottone: String
        let bottoneBg: Color
        let bottoneInk: Color
    }

    private let slide: [Contenuto] = [
        .init(titolo: "Niente\nmappa.",
              testo: "Durante il giro l'app non mostra strade, frecce né la tua posizione. Cammini, chiedi, sbagli. È il gioco.",
              bg: Palette.corallo, ink: Palette.inchiostro, bottone: "Avanti",
              bottoneBg: Palette.inchiostro, bottoneInk: Palette.crema),
        .init(titolo: "Segna i\npunti.",
              testo: "Un tap quando passi, quando ti fermi a mangiare o bere, quando chiedi la strada. La posizione si legge solo in quel momento.",
              bg: Palette.lilla, ink: Palette.inchiostro, bottone: "Avanti",
              bottoneBg: Palette.inchiostro, bottoneInk: Palette.crema),
        .init(titolo: "Scopri il\ngiro.",
              testo: "Alla chiusura la mappa si accende: il percorso vero, le soste, i punti. E una carta da mandare al gruppo.",
              bg: Palette.verde, ink: Palette.crema, bottone: "Ci sto",
              bottoneBg: Palette.acido, bottoneInk: Palette.inchiostro),
    ]

    var body: some View {
        let c = slide[pagina]
        ZStack {
            c.bg.ignoresSafeArea()
                .animation(.easeInOut(duration: 0.3), value: pagina)
            VStack(spacing: 16) {
                HStack {
                    Occhiello("\(pagina + 1) di 3")
                    Spacer()
                    Button("Salta", action: fine)
                        .buttonStyle(TextLinkStyle(ink: c.ink))
                }
                .frame(height: 44)

                TabView(selection: $pagina) {
                    ForEach(slide.indices, id: \.self) { i in
                        VStack(spacing: 16) {
                            illustrazione(i)
                                .frame(maxWidth: .infinity, maxHeight: .infinity)
                            Titolo(slide[i].titolo, size: 54)
                            Paragrafo(slide[i].testo, size: 19)
                        }
                        .tag(i)
                    }
                }
                .tabViewStyle(.page(indexDisplayMode: .never))

                PageDots(count: 3, current: pagina, ink: c.ink)
                Button(c.bottone) {
                    if pagina < 2 {
                        withAnimation(.spring(response: 0.4, dampingFraction: 0.9)) { pagina += 1 }
                    } else {
                        fine()
                    }
                }
                .buttonStyle(BigButtonStyle(fill: c.bottoneBg, ink: c.bottoneInk))
            }
            .padding(.horizontal, 22)
            .padding(.top, 12)
            .padding(.bottom, 8)
            .foregroundStyle(c.ink)
        }
    }

    @ViewBuilder
    private func illustrazione(_ i: Int) -> some View {
        switch i {
        case 0:
            ZStack(alignment: .topLeading) {
                Arcano.viandante(occhi: .benda, bocca: .sorriso, corpo: Palette.senape)
                    .frame(width: 270)
                    .frame(maxWidth: .infinity, maxHeight: .infinity)
                Stella(text: "Niente\nMaps", fill: Palette.crema, size: 100, fontSize: 18, angle: -12)
                    .padding(.top, 30)
            }
        case 1:
            ZStack {
                Arcano.oste()
                    .frame(width: 230)
                    .padding(.top, 60)
                    .frame(maxWidth: .infinity, maxHeight: .infinity)
                Adesivo(text: "Checkpoint +2", fill: Palette.acido, angle: -10)
                    .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)
                    .padding(.top, 20)
                    .padding(.leading, 4)
                Adesivo(text: "Sosta", fill: Palette.corallo, angle: 8)
                    .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topTrailing)
                    .padding(.top, 90)
                Adesivo(text: "Passante", fill: Palette.crema, angle: -6)
                    .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .bottomLeading)
                    .padding(.bottom, 30)
                    .padding(.leading, 10)
            }
        default:
            CartaGiro()
                .rotationEffect(.degrees(-4))
                .frame(maxWidth: .infinity, maxHeight: .infinity)
        }
    }
}

/// La carta del giro (anteprima nella terza slide).
struct CartaGiro: View {
    var body: some View {
        VStack(spacing: 8) {
            HStack {
                Occhiello("XII")
                Spacer()
                Occhiello("Il giro di Isola")
            }
            .padding(.horizontal, 6)
            .padding(.top, 2)
            ZStack {
                RoundedRectangle(cornerRadius: 22).fill(Palette.senape)
                Canvas { ctx, size in
                    let sx = size.width / 230, sy = size.height / 190
                    func p(_ x: CGFloat, _ y: CGFloat) -> CGPoint { CGPoint(x: x * sx, y: y * sy) }
                    var path = Path()
                    path.move(to: p(24, 160))
                    path.addCurve(to: p(120, 115), control1: p(60, 100), control2: p(90, 175))
                    path.addCurve(to: p(206, 130), control1: p(150, 55), control2: p(190, 70))
                    ctx.stroke(path, with: .color(Palette.inchiostro),
                               style: StrokeStyle(lineWidth: 7, lineCap: .round, dash: [1, 14]))
                    for (pt, c) in [(p(24, 160), Palette.corallo), (p(120, 115), Palette.lilla), (p(206, 130), Palette.acido)] {
                        let r = CGRect(x: pt.x - 10, y: pt.y - 10, width: 20, height: 20)
                        ctx.fill(Path(ellipseIn: r), with: .color(c))
                        ctx.stroke(Path(ellipseIn: r), with: .color(Palette.inchiostro), lineWidth: 4)
                    }
                }
            }
            .frame(width: 226, height: 186)
            Titolo("6,4 km · 3 soste", size: 24, align: .center)
                .padding(.bottom, 4)
        }
        .padding(12)
        .frame(width: 250)
        .foregroundStyle(Palette.inchiostro)
        .background(RoundedRectangle(cornerRadius: 30).fill(Palette.crema))
        .overlay(RoundedRectangle(cornerRadius: 30).strokeBorder(Palette.acido, lineWidth: 6).padding(-6))
        .accessibilityElement(children: .ignore)
        .accessibilityLabel("Esempio di carta del giro: 6,4 km e 3 soste")
    }
}

// MARK: - 5 · Login

struct LoginView: View {
    var entra: () -> Void
    @AppStorage("accesso") private var accesso = ""
    @State private var maggiorenne = false
    @State private var avvisoEta = false

    var body: some View {
        Screen(bg: Palette.crema, grain: true, spacing: 14) {
            Arcano.viandante()
                .frame(width: 170)
                .padding(.top, 10)
            Titolo("Chi\ncammina?", size: 58, align: .center)
            Paragrafo("Un account salva i tuoi giri, i posti e la squadra. Niente spam, promesso.",
                      size: 18, align: .center)
            Spacer(minLength: 0)
            Button("Continua con Apple") { accedi("apple") }
                .buttonStyle(BigButtonStyle(fill: Palette.inchiostro, ink: Palette.crema, fontSize: 20, uppercase: false))
            Button("Continua con Google") { accedi("google") }
                .buttonStyle(BigButtonStyle(fill: .white, ink: Palette.inchiostro, fontSize: 20, uppercase: false))
            Button("Usa la mail") { accedi("mail") }
                .buttonStyle(BigButtonStyle(fill: .clear, ink: Palette.inchiostro, fontSize: 20, uppercase: false,
                                            outline: Palette.inchiostro))
            Toggle(isOn: $maggiorenne) {
                Text("Ho almeno 18 anni e accetto **termini** e **privacy**")
                    .font(Rubik.semibold.size(16))
            }
            .toggleStyle(SpuntaStyle(evidenzia: avvisoEta))
            .padding(.vertical, 4)
        }
    }

    // Per ora l'accesso è finto: salva solo il metodo scelto sul telefono.
    // Apple/Google/mail veri arrivano con il backend (Supabase).
    private func accedi(_ metodo: String) {
        guard maggiorenne else {
            withAnimation(.spring(response: 0.3, dampingFraction: 0.4)) { avvisoEta = true }
            UINotificationFeedbackGenerator().notificationOccurred(.warning)
            return
        }
        accesso = metodo
        entra()
    }
}

/// Spunta tonda; diventa corallo se si prova ad entrare senza averla messa.
struct SpuntaStyle: ToggleStyle {
    var evidenzia = false
    func makeBody(configuration: Configuration) -> some View {
        Button {
            configuration.isOn.toggle()
        } label: {
            HStack(spacing: 12) {
                ZStack {
                    RoundedRectangle(cornerRadius: 7)
                        .fill(configuration.isOn ? Palette.inchiostro : (evidenzia ? Palette.corallo : .white))
                    RoundedRectangle(cornerRadius: 7)
                        .strokeBorder(Palette.inchiostro, lineWidth: 2.5)
                    if configuration.isOn {
                        Image(systemName: "checkmark")
                            .font(.system(size: 14, weight: .black))
                            .foregroundStyle(Palette.crema)
                    }
                }
                .frame(width: 26, height: 26)
                configuration.label
                    .multilineTextAlignment(.leading)
                    .frame(maxWidth: .infinity, alignment: .leading)
            }
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .foregroundStyle(Palette.inchiostro)
        .accessibilityAddTraits(configuration.isOn ? .isSelected : [])
    }
}
