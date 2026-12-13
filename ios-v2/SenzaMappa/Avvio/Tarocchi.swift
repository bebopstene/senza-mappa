import SwiftData
import SwiftUI

/// Collezione dei 22 tarocchi: si sbloccano con i traguardi di tutti i giri chiusi.
/// Le carte bloccate mostrano il dorso, il traguardo e quanto manca.
struct TarocchiSheet: View {
    @Query(filter: #Predicate<Camminata> { $0.chiusa != nil }) private var chiuse: [Camminata]
    @Environment(\.dismiss) private var dismiss
    @State private var aperto: Tarocco?

    var body: some View {
        let stat = Statistiche(chiuse)
        let presi = Collezione.mazzo.filter { $0.sbloccato(stat) }.count
        ScrollView {
            VStack(alignment: .leading, spacing: 14) {
                HStack {
                    Occhiello("Tarocchi")
                    Spacer()
                    Button("Chiudi") { dismiss() }.buttonStyle(TextLinkStyle())
                }
                Titolo("Il vostro\nmazzo", size: 50)
                Paragrafo("\(presi) su \(Collezione.mazzo.count). Ogni carta ha il suo traguardo: camminate e si girano.",
                          size: 17)
                LazyVGrid(columns: [GridItem(.flexible(), spacing: 12), GridItem(.flexible(), spacing: 12)], spacing: 14) {
                    ForEach(Collezione.mazzo) { t in
                        Button { aperto = t } label: {
                            CartaMini(tarocco: t, stat: stat)
                        }
                        .buttonStyle(.plain)
                    }
                }
            }
            .padding(22)
        }
        .foregroundStyle(Palette.inchiostro)
        .background(Palette.lilla.ignoresSafeArea())
        .presentationCornerRadius(32)
        .sheet(item: $aperto) { t in
            CartaDettaglio(tarocco: t, stat: stat)
        }
    }
}

/// Carta piccola della griglia: fronte se sbloccata, dorso con barra se no.
struct CartaMini: View {
    let tarocco: Tarocco
    let stat: Statistiche

    var body: some View {
        let preso = tarocco.sbloccato(stat)
        VStack(spacing: 6) {
            ZStack {
                RoundedRectangle(cornerRadius: 20).fill(preso ? tarocco.sfondo : Palette.inchiostro)
                if preso {
                    tarocco.figura.padding(14)
                } else {
                    Dorso()
                }
            }
            .frame(height: 150)
            Text(tarocco.numero).font(Rubik.black.size(14))
            Text(preso ? tarocco.nome : "???")
                .font(Rubik.extrabold.size(16))
                .lineLimit(1)
                .minimumScaleFactor(0.8)
            if !preso {
                Barretta(valore: tarocco.progresso(stat))
                Text(tarocco.conteggio(stat)).font(Rubik.medium.size(13)).monospacedDigit()
            }
        }
        .padding(10)
        .background(RoundedRectangle(cornerRadius: 26).fill(Palette.crema))
        .overlay(RoundedRectangle(cornerRadius: 26).strokeBorder(preso ? tarocco.sfondo : .clear, lineWidth: 4))
        .rotationEffect(.degrees(preso ? (tarocco.numero.count % 2 == 0 ? 2 : -2) : 0))
        .accessibilityElement(children: .combine)
        .accessibilityLabel(preso ? "\(tarocco.nome), sbloccata" : "Carta \(tarocco.numero) bloccata, \(tarocco.conteggio(stat))")
    }
}

/// Dorso della carta bloccata: stelle e un punto di domanda.
struct Dorso: View {
    var body: some View {
        ZStack {
            Starburst().fill(Palette.crema.opacity(0.12)).padding(18)
            Text("?").font(Rubik.black.size(56)).foregroundStyle(Palette.crema)
        }
    }
}

struct Barretta: View {
    let valore: Double
    var body: some View {
        GeometryReader { g in
            ZStack(alignment: .leading) {
                Capsule().fill(Palette.inchiostro.opacity(0.12))
                Capsule().fill(Palette.corallo).frame(width: max(8, g.size.width * valore))
            }
        }
        .frame(height: 8)
    }
}

/// Una carta aperta: fronte grande se presa, traguardo e quanto manca se no.
struct CartaDettaglio: View {
    let tarocco: Tarocco
    let stat: Statistiche
    @Environment(\.dismiss) private var dismiss

    var body: some View {
        let preso = tarocco.sbloccato(stat)
        VStack(spacing: 16) {
            HStack {
                Occhiello(tarocco.numero)
                Spacer()
                Button("Chiudi") { dismiss() }.buttonStyle(TextLinkStyle())
            }
            ZStack {
                RoundedRectangle(cornerRadius: 30).fill(preso ? tarocco.sfondo : Palette.inchiostro)
                Grain().clipShape(RoundedRectangle(cornerRadius: 30))
                if preso { tarocco.figura.padding(30) } else { Dorso() }
            }
            .frame(height: 320)
            .overlay(RoundedRectangle(cornerRadius: 30).strokeBorder(.white, lineWidth: 6).padding(-6))
            .rotationEffect(.degrees(-2))
            Titolo(preso ? tarocco.nome : "Carta coperta", size: 40, align: .center)
            Paragrafo(tarocco.come, size: 18, weight: .bold, align: .center)
            if !preso {
                Barretta(valore: tarocco.progresso(stat)).padding(.horizontal, 30)
                Text(tarocco.conteggio(stat)).font(Rubik.bold.size(17)).monospacedDigit()
            } else {
                Adesivo(text: "Presa", fill: Palette.acido)
            }
            Spacer(minLength: 0)
        }
        .padding(22)
        .foregroundStyle(Palette.inchiostro)
        .background(Palette.crema.ignoresSafeArea())
        .presentationDetents([.large])
        .presentationCornerRadius(32)
    }
}
