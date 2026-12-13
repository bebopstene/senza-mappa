import SwiftUI

/// Timbro grande inclinato che compare dopo ogni punto ("CHECKPOINT +2", "TROPPO VICINO").
struct Timbro: View {
    let titolo: String
    let sotto: String
    var fill: Color = Palette.acido

    var body: some View {
        VStack(spacing: 6) {
            Text(titolo.uppercased())
                .font(Rubik.black.size(34))
                .multilineTextAlignment(.center)
                .minimumScaleFactor(0.6)
                .lineLimit(2)
            Text(sotto)
                .font(Rubik.semibold.size(16))
                .multilineTextAlignment(.center)
        }
        .foregroundStyle(Palette.inchiostro)
        .padding(.vertical, 18)
        .padding(.horizontal, 24)
        .background(RoundedRectangle(cornerRadius: 30).fill(fill))
        .overlay(RoundedRectangle(cornerRadius: 30).strokeBorder(.white, lineWidth: 6).padding(-6))
        .rotationEffect(.degrees(-5))
        .accessibilityElement(children: .combine)
    }
}

/// Barra in basso "Checkpoint salvato · ANNULLA 5 s": il conto alla rovescia è visibile.
struct BarraAnnulla: View {
    let testo: String
    let azione: String
    let secondi: Int
    let iniziata: Date
    var onAzione: () -> Void

    var body: some View {
        TimelineView(.periodic(from: iniziata, by: 0.25)) { ctx in
            let restano = max(0, Double(secondi) - ctx.date.timeIntervalSince(iniziata))
            HStack(spacing: 12) {
                Text(testo)
                    .font(Rubik.bold.size(17))
                    .lineLimit(1)
                    .minimumScaleFactor(0.8)
                Spacer(minLength: 4)
                Button(action: onAzione) {
                    HStack(spacing: 6) {
                        Text(azione.uppercased()).font(Rubik.black.size(16))
                        Text("\(Int(restano.rounded(.up))) s").font(Rubik.bold.size(15)).monospacedDigit()
                    }
                    .padding(.vertical, 10)
                    .padding(.horizontal, 16)
                    .background(Capsule().fill(Palette.acido))
                    .foregroundStyle(Palette.inchiostro)
                }
                .accessibilityLabel("\(azione), restano \(Int(restano.rounded(.up))) secondi")
            }
            .padding(.leading, 20)
            .padding(.trailing, 8)
            .padding(.vertical, 8)
            .foregroundStyle(Palette.crema)
            .background(
                Capsule().fill(Palette.inchiostro)
                    .overlay(alignment: .leading) {
                        GeometryReader { g in
                            Capsule().fill(Palette.crema.opacity(0.12))
                                .frame(width: g.size.width * restano / Double(secondi))
                        }
                    }
                    .clipShape(Capsule())
            )
        }
    }
}

/// Stato del timbro + barra di annullamento, condiviso dalla camminata.
struct Avviso: Identifiable, Equatable {
    let id = UUID()
    let titolo: String
    let sotto: String
    let fill: Color
    let barra: String
    /// Azione della barra: "Annulla" (5 s) o "Riapri" (10 s).
    let azione: String
    let secondi: Int
    let iniziato = Date()
    /// Punto da cancellare con Annulla.
    let punto: UUID?

    static func == (a: Avviso, b: Avviso) -> Bool { a.id == b.id }
}
