import SwiftData
import SwiftUI
import UIKit

struct HomeView: View {
    var nuovoGiro: () -> Void
    var riprendi: (UUID) -> Void
    var apri: (UUID) -> Void

    @Query(sort: \Camminata.iniziata, order: .reverse) private var camminate: [Camminata]
    @State private var profilo = false
    @State private var foglio: FoglioHome?

    private var aperta: Camminata? { camminate.first(where: \.aperta) }
    private var chiuse: [Camminata] { Array(camminate.filter { !$0.aperta }.prefix(2)) }

    var body: some View {
        Screen(bg: Palette.lilla, spacing: 14) {
            HStack {
                Titolo("Senza\nMappa", size: 30)
                Button { profilo = true } label: {
                    Arcano(corpo: Palette.rosa, cappello: .cappuccio, occhi: .mezzaluna, bocca: .ghigno, adesivo: false)
                        .frame(width: 44, height: 38)
                        .frame(width: 52, height: 52)
                        .background(Circle().fill(Palette.inchiostro))
                }
                .accessibilityLabel("Profilo")
            }

            if let aperta {
                Button { riprendi(aperta.id) } label: {
                    HStack {
                        Text("Giro aperto da \(minutiDa(aperta.iniziata))")
                        Spacer()
                        Text("Riprendi").font(Rubik.black.size(17))
                    }
                }
                .buttonStyle(PillStyle(fill: Palette.senape, fullWidth: true))
            }

            ZStack(alignment: .topLeading) {
                Arcano.viandante()
                    .frame(width: 250)
                    .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .bottom)
                Stella(text: "Niente\nmappe", fill: Palette.acido, size: 104, angle: -12)
                    .offset(x: -10)
            }
            .frame(height: aperta == nil ? 210 : 160)

            Button("Parti", action: nuovoGiro)
                .buttonStyle(BigButtonStyle(height: 76, fontSize: 30))

            if !chiuse.isEmpty {
                Occhiello("Ultime camminate")
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .padding(.top, 4)
                ForEach(chiuse) { c in
                    Button { apri(c.id) } label: {
                        Biglietto(sinistra: c.nome,
                                  destra: "\(Punteggio.calcola(c).totale) punti",
                                  buchi: Palette.lilla)
                    }
                    .buttonStyle(.plain)
                }
            } else {
                Paragrafo("Il primo giro è il più difficile. Poi diventa un vizio.", size: 16, align: .center)
                    .padding(.top, 4)
            }

            Spacer(minLength: 0)
            // le tre collezioni: tarocchi, posti, foto
            HStack(spacing: 10) {
                Tessera(titolo: "Tarocchi", simbolo: "rectangle.portrait.on.rectangle.portrait.fill", fill: Palette.senape) { foglio = .tarocchi }
                Tessera(titolo: "Posti", simbolo: "mappin.and.ellipse", fill: Palette.acido) { foglio = .posti }
                Tessera(titolo: "Foto", simbolo: "camera.fill", fill: Palette.corallo) { foglio = .foto }
            }
            HStack(spacing: 8) {
                Button("Archivio") { foglio = .archivio }
                    .buttonStyle(PillStyle(fullWidth: true))
                Button("Premium") { foglio = .premium }
                    .buttonStyle(PillStyle(fill: Palette.rosa, fullWidth: true))
            }
        }
        .sheet(isPresented: $profilo) { ProfiloSheet() }
        .sheet(item: $foglio) { f in
            switch f {
            case .posti: PostiSheet()
            case .archivio:
                ArchivioSheet(apri: { id in
                    foglio = nil
                    apri(id)
                })
            case .premium: PremiumSheet()
            case .tarocchi: TarocchiSheet()
            case .foto: FotoSheet()
            }
        }
    }

    private func minutiDa(_ d: Date) -> String {
        let m = Int(Date.now.timeIntervalSince(d) / 60)
        return m < 60 ? "\(m)'" : "\(m / 60)h \(m % 60)'"
    }
}

enum FoglioHome: String, Identifiable {
    case posti, archivio, premium, tarocchi, foto
    var id: String { rawValue }
}

/// Tessera quadrata della home per le collezioni.
struct Tessera: View {
    let titolo: String
    let simbolo: String
    let fill: Color
    var azione: () -> Void

    var body: some View {
        Button(action: azione) {
            VStack(spacing: 6) {
                Image(systemName: simbolo).font(.system(size: 24, weight: .bold))
                Text(titolo).font(Rubik.extrabold.size(16))
            }
            .foregroundStyle(Palette.inchiostro)
            .frame(maxWidth: .infinity, minHeight: 78)
            .background(RoundedRectangle(cornerRadius: 24).fill(fill))
            .overlay(RoundedRectangle(cornerRadius: 24).strokeBorder(Palette.inchiostro, lineWidth: 3))
            .contentShape(RoundedRectangle(cornerRadius: 24))
        }
        .buttonStyle(.plain)
    }
}

/// Card a biglietto con i due buchi laterali (Ultime camminate).
struct Biglietto: View {
    let sinistra: String
    let destra: String
    var buchi: Color

    var body: some View {
        HStack {
            Text(sinistra).font(Rubik.bold.size(17))
            Spacer()
            Text(destra).font(Rubik.extrabold.size(17))
        }
        .padding(.vertical, 14)
        .padding(.horizontal, 18)
        .background(RoundedRectangle(cornerRadius: 22).fill(Palette.crema))
        .overlay(alignment: .leading) { Circle().fill(buchi).frame(width: 18).offset(x: -9) }
        .overlay(alignment: .trailing) { Circle().fill(buchi).frame(width: 18).offset(x: 9) }
    }
}

struct ProfiloSheet: View {
    @AppStorage("onboardingFatto") private var onboardingFatto = true
    @AppStorage("accesso") private var accesso = ""
    @Environment(\.dismiss) private var dismiss

    var body: some View {
        Screen(bg: Palette.crema, grain: true) {
            Occhiello("Profilo").padding(.top, 12)
            Titolo("Ciao,\nviandante", size: 44, align: .center)
            Paragrafo(accesso.isEmpty ? "Non hai fatto l'accesso." : "Accesso con \(accesso) (di prova, solo su questo telefono).",
                      size: 17, align: .center)
            Spacer()
            Button("Esci e rifai l'onboarding") {
                accesso = ""
                onboardingFatto = false
                dismiss()
            }
            .buttonStyle(BigButtonStyle(fill: .clear, ink: Palette.inchiostro, fontSize: 18, uppercase: false, outline: Palette.inchiostro))
            Button("Chiudi") { dismiss() }
                .buttonStyle(BigButtonStyle())
        }
        .presentationDetents([.medium])
        .presentationCornerRadius(32)
    }
}
