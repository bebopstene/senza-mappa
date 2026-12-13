import SwiftUI

/// Flusso 7 · Il foglio premium. Ogni lucchetto apre questo stesso foglio e poi riporta dov'eri.
/// Il ciclo base è uguale per tutti, punteggio compreso.
/// Pagamenti veri (StoreKit) non ancora: per ora c'è "Prova premium" per il QA.
struct PremiumSheet: View {
    @AppStorage(Premium.chiave) private var premium = false
    @Environment(\.dismiss) private var dismiss

    private let righe: [(String, String, String)] = [
        ("Avvio", "Solo io o fino a 3 amici", "Squadre da 4 in su"),
        ("Checkpoint", "A mano, promemoria", "Automatici via notifica"),
        ("Durante", "Sosta, passante, mi sono perso", "Nebbia, indizio a parole"),
        ("Chiusura", "Punteggio, percorso, carta", "Premiazione, badge, statistiche"),
        ("Dopo", "Archivio dei tuoi giri", "Nebbia totale, sfide tra squadre"),
    ]

    var body: some View {
        ScrollView {
            VStack(spacing: 14) {
                HStack {
                    Occhiello("Premium")
                    Spacer()
                    Button("Chiudi") { dismiss() }.buttonStyle(TextLinkStyle())
                }
                ZStack(alignment: .topTrailing) {
                    Arcano.viandante(corpo: Palette.rosa).frame(width: 170)
                        .frame(maxWidth: .infinity)
                    Stella(text: "Pro", fill: Palette.acido, size: 90, fontSize: 24, angle: 12)
                }
                Titolo("Più gente,\nmeno fatica", size: 46, align: .center)
                Paragrafo("Il gioco è tutto gratis. Il premium aggiunge squadre grandi, automatici, nebbia e premiazione.",
                          size: 17, align: .center)

                VStack(spacing: 0) {
                    HStack {
                        Text("").frame(width: 92, alignment: .leading)
                        Text("Free").font(Rubik.black.size(15)).frame(maxWidth: .infinity, alignment: .leading)
                        Text("Premium").font(Rubik.black.size(15)).frame(maxWidth: .infinity, alignment: .leading)
                    }
                    .padding(.bottom, 8)
                    ForEach(righe, id: \.0) { voce, free, pro in
                        HStack(alignment: .top) {
                            Text(voce).font(Rubik.extrabold.size(15)).frame(width: 92, alignment: .leading)
                            Text(free).font(Rubik.medium.size(15)).frame(maxWidth: .infinity, alignment: .leading)
                            Text(pro).font(Rubik.bold.size(15)).frame(maxWidth: .infinity, alignment: .leading)
                        }
                        .padding(.vertical, 10)
                        .overlay(alignment: .top) { Rectangle().fill(Palette.inchiostro.opacity(0.12)).frame(height: 1) }
                    }
                }
                .padding(18)
                .background(RoundedRectangle(cornerRadius: 26).fill(Palette.crema))

                Button("Abbonati · presto") {}
                    .buttonStyle(BigButtonStyle(fill: Palette.inchiostro.opacity(0.35)))
                    .disabled(true)
                Paragrafo("Prezzo e prova gratis si decidono più avanti.", size: 15, align: .center)

                Toggle(isOn: $premium) {
                    VStack(alignment: .leading, spacing: 2) {
                        Text("Prova premium").font(Rubik.extrabold.size(18))
                        Text("Solo per i test: sblocca tutto su questo telefono.").font(Rubik.medium.size(15))
                    }
                }
                .tint(Palette.verde)
                .padding(16)
                .background(RoundedRectangle(cornerRadius: 26).fill(Palette.acido))

                Button(premium ? "Torna dov'eri" : "Non ora") { dismiss() }
                    .buttonStyle(TextLinkStyle())
            }
            .padding(22)
        }
        .foregroundStyle(Palette.inchiostro)
        .background(Palette.rosa.ignoresSafeArea())
        .presentationCornerRadius(32)
    }
}
