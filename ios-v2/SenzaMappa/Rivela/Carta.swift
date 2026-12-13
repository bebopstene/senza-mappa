import SwiftData
import SwiftUI
import UIKit

/// La carta del giro: ogni giro chiuso diventa un arcano da mandare al gruppo.
/// L'arcano è pescato a caso ma sempre lo stesso per quel giro (dipende dal suo id).
struct ArcanoDelMazzo {
    let numero: String
    let nome: String
    let sfondo: Color
    let ink: Color
    let figura: Arcano

    static let mazzo: [ArcanoDelMazzo] = [
        .init(numero: "0", nome: "Il Viandante", sfondo: Palette.senape, ink: Palette.inchiostro, figura: .viandante()),
        .init(numero: "I", nome: "L'Oste", sfondo: Palette.acido, ink: Palette.inchiostro, figura: .oste()),
        .init(numero: "II", nome: "Il Passante", sfondo: Palette.lilla, ink: Palette.inchiostro, figura: .passante()),
        .init(numero: "III", nome: "La Corridora", sfondo: Palette.corallo, ink: Palette.inchiostro, figura: .corridora()),
        .init(numero: "IV", nome: "La Bendata", sfondo: Palette.rosa, ink: Palette.inchiostro,
              figura: .viandante(occhi: .benda, bocca: .sorriso, corpo: Palette.senape)),
        .init(numero: "V", nome: "Lo Sbirciatore", sfondo: Palette.blu, ink: Palette.crema,
              figura: .passante(corpo: Palette.acido, occhi: .grandi)),
        .init(numero: "VI", nome: "Il Fornaio", sfondo: Palette.verde, ink: Palette.crema,
              figura: .oste(corpo: Palette.crema, occhi: .grandi, bocca: .piatta)),
        .init(numero: "VII", nome: "La Notturna", sfondo: Palette.inchiostro, ink: Palette.crema,
              figura: .corridora(corpo: Palette.blu, occhi: .mezzaluna)),
    ]

    static func per(_ c: Camminata) -> ArcanoDelMazzo {
        // hash stabile tra un avvio e l'altro (hashValue di Swift cambia ogni volta)
        let somma = c.id.uuidString.unicodeScalars.reduce(0) { $0 &+ Int($1.value) }
        return mazzo[somma % mazzo.count]
    }
}

struct CartaGiroGrande: View {
    let camminata: Camminata

    var body: some View {
        let a = ArcanoDelMazzo.per(camminata)
        let r = Punteggio.calcola(camminata)
        VStack(spacing: 10) {
            HStack {
                Occhiello(a.numero)
                Spacer()
                Occhiello(camminata.iniziata.formatted(.dateTime.weekday(.abbreviated).day().month(.abbreviated)))
            }
            ZStack {
                RoundedRectangle(cornerRadius: 26).fill(a.sfondo)
                Grain().clipShape(RoundedRectangle(cornerRadius: 26))
                a.figura.frame(width: 210)
            }
            .frame(height: 260)
            Titolo(a.nome, size: 34, align: .center)
            Text(camminata.nome)
                .font(Rubik.bold.size(18))
            Text("\(Punteggio.km(r.metri)) · \(r.soste) soste · \(r.totale) punti".uppercased())
                .font(Rubik.extrabold.size(15))
                .tracking(1)
        }
        .padding(16)
        .frame(width: 320)
        .foregroundStyle(Palette.inchiostro)
        .background(RoundedRectangle(cornerRadius: 34).fill(Palette.crema))
        .overlay(RoundedRectangle(cornerRadius: 34).strokeBorder(a.sfondo, lineWidth: 8).padding(-8))
        .padding(12)
    }
}

struct CartaSheet: View {
    let camminata: Camminata
    @Environment(\.dismiss) private var dismiss
    @State private var immagine: UIImage?
    @State private var girata = false

    var body: some View {
        let a = ArcanoDelMazzo.per(camminata)
        ScrollView {
            VStack(spacing: 16) {
                HStack {
                    Occhiello("La vostra carta")
                    Spacer()
                    Button("Chiudi") { dismiss() }.buttonStyle(TextLinkStyle())
                }
                CartaGiroGrande(camminata: camminata)
                    .rotation3DEffect(.degrees(girata ? 0 : 90), axis: (x: 0, y: 1, z: 0))
                    .rotationEffect(.degrees(girata ? -3 : 0))
                    .onAppear {
                        withAnimation(.spring(response: 0.7, dampingFraction: 0.6).delay(0.15)) { girata = true }
                    }
                Paragrafo("È uscito \(a.nome). Pescata a caso, ma resta quella di questo giro.", size: 16, align: .center)
                if let immagine {
                    ShareLink(item: Image(uiImage: immagine),
                              preview: SharePreview(camminata.nome, image: Image(uiImage: immagine))) {
                        Text("Condividi la carta")
                            .font(Rubik.extrabold.size(22))
                            .textCase(.uppercase)
                            .frame(maxWidth: .infinity).frame(height: 68)
                            .background(Capsule().fill(Palette.inchiostro))
                            .foregroundStyle(Palette.crema)
                    }
                }
            }
            .padding(22)
        }
        .foregroundStyle(Palette.inchiostro)
        .background(Palette.senape.ignoresSafeArea())
        .presentationCornerRadius(32)
        .task { immagine = rendi() }
    }

    @MainActor
    private func rendi() -> UIImage? {
        let r = ImageRenderer(content: CartaGiroGrande(camminata: camminata).background(Palette.senape))
        r.scale = 3
        return r.uiImage
    }
}

// MARK: - Premiazione (premium)

/// Passa il telefono: ognuno vota il momento migliore del giro.
struct PremiazioneSheet: View {
    @Bindable var camminata: Camminata
    @Environment(\.dismiss) private var dismiss
    @State private var turno = 0
    @State private var voti: [UUID: Int] = [:]
    @State private var scelto: UUID?

    private var momenti: [Punto] {
        camminata.puntiOrdinati.filter { [.sosta, .passante, .perso, .indizio].contains($0.tipoPunto) }
    }

    private var finito: Bool { turno >= camminata.persone.count }

    var body: some View {
        Screen(bg: Palette.lilla, spacing: 14) {
            HStack {
                Occhiello("Premiazione")
                Spacer()
                Button("Chiudi") { dismiss() }.buttonStyle(TextLinkStyle())
            }
            .padding(.top, 10)
            if momenti.isEmpty {
                Spacer()
                Titolo("Niente da\npremiare", size: 44, align: .center)
                Paragrafo("Nessuna sosta, nessun passante. Un giro da duri.", size: 18, align: .center)
                Spacer()
            } else if finito {
                vincitore
            } else {
                Titolo("Tocca a\n\(camminata.persone[turno])", size: 50)
                Paragrafo("Il momento migliore del giro?", size: 18)
                ScrollView {
                    VStack(spacing: 8) {
                        ForEach(momenti) { m in
                            Button { scelto = m.id } label: {
                                HStack {
                                    Text(descrizione(m)).font(Rubik.bold.size(17))
                                    Spacer()
                                    if scelto == m.id { Image(systemName: "checkmark").font(.system(size: 15, weight: .black)) }
                                }
                                .padding(16)
                                .background(RoundedRectangle(cornerRadius: 22).fill(scelto == m.id ? Palette.acido : Palette.crema))
                            }
                            .buttonStyle(.plain)
                        }
                    }
                }
                Button(turno + 1 < camminata.persone.count ? "Passa a \(camminata.persone[turno + 1])" : "Vediamo chi vince") {
                    guard let s = scelto else { return }
                    voti[s, default: 0] += 1
                    scelto = nil
                    withAnimation { turno += 1 }
                    if finito {
                        camminata.momentoMigliore = voti.max { $0.value < $1.value }?.key
                    }
                }
                .buttonStyle(BigButtonStyle(fontSize: 19, uppercase: false))
                .disabled(scelto == nil)
            }
        }
        .presentationCornerRadius(32)
    }

    @ViewBuilder
    private var vincitore: some View {
        Spacer()
        Stella(text: "Vince", fill: Palette.acido, size: 150, fontSize: 36, angle: -10)
        if let id = camminata.momentoMigliore, let m = momenti.first(where: { $0.id == id }) {
            Titolo(descrizione(m), size: 36, align: .center)
            Paragrafo("\(voti[id] ?? 0) voti su \(camminata.persone.count).", size: 18, align: .center)
        }
        Spacer()
        Button("Fatto") { dismiss() }.buttonStyle(BigButtonStyle())
    }

    private func descrizione(_ p: Punto) -> String {
        let ora = p.quando.formatted(date: .omitted, time: .shortened)
        switch p.tipoPunto {
        case .sosta: return "\(p.nomePosto ?? "Sosta") · \(ora)"
        case .passante: return "\(p.chi ?? "Qualcuno") chiede la strada · \(ora)"
        case .perso: return "La mappa della vergogna · \(ora)"
        case .indizio: return "L'indizio · \(ora)"
        default: return ora
        }
    }
}
