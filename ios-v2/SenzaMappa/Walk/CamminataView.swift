import SwiftData
import SwiftUI
import UIKit

/// Camminata alla cieca. PROVVISORIA: il flusso non è ancora disegnato.
/// Serve per provare il giro sul telefono: checkpoint a mano e chiusura tenendo premuto.
/// Nessuna mappa, coordinata o direzione a schermo (R4).
struct CamminataView: View {
    let id: UUID
    var esci: () -> Void

    @Query private var trovate: [Camminata]
    @EnvironmentObject private var posizione: Posizione
    @Environment(\.modelContext) private var db

    @State private var timbro: String?
    @State private var salvo = false
    @State private var tenuta: CGFloat = 0

    init(id: UUID, esci: @escaping () -> Void) {
        self.id = id
        self.esci = esci
        _trovate = Query(filter: #Predicate<Camminata> { $0.id == id })
    }

    var body: some View {
        if let c = trovate.first {
            contenuto(c)
        } else {
            Screen(bg: Palette.crema) {
                Spacer()
                Titolo("Giro\nsparito", size: 44, align: .center)
                Spacer()
                Button("Torna a casa", action: esci).buttonStyle(BigButtonStyle())
            }
        }
    }

    private func contenuto(_ c: Camminata) -> some View {
        let checkpoint = c.punti.filter { $0.tipo == "checkpoint" }.count
        return Screen(bg: Palette.senape, grain: true, spacing: 14) {
            HStack {
                Button(action: esci) {
                    Image(systemName: "chevron.left")
                        .font(.system(size: 17, weight: .heavy))
                        .frame(width: 44, height: 44)
                        .background(Circle().fill(Palette.inchiostro.opacity(0.12)))
                }
                .accessibilityLabel("Torna alla home, il giro resta aperto")
                Occhiello(c.nome)
                Spacer()
                Cronometro(da: c.iniziata, size: 28)
            }
            .frame(height: 44)

            Spacer(minLength: 0)
            ZStack {
                Arcano.viandante(occhi: .benda, bocca: .sorriso)
                    .frame(width: 220)
                if let timbro {
                    Adesivo(text: timbro, fill: Palette.acido, angle: -10)
                        .transition(.scale(scale: 2).combined(with: .opacity))
                        .offset(y: -40)
                }
            }
            .frame(height: 220)

            Titolo("\(checkpoint) checkpoint", size: 40, align: .center)
            Paragrafo("Niente mappa. Chiedi, sbaglia, segna.", size: 18, weight: .semibold, align: .center)
            Paragrafo("Schermata provvisoria: il flusso della camminata va ancora disegnato.", size: 14, align: .center)
                .opacity(0.7)

            Spacer(minLength: 0)
            Button {
                Task { await segna(c) }
            } label: {
                if salvo { ProgressView().tint(Palette.crema) } else { Text("Checkpoint") }
            }
            .buttonStyle(BigButtonStyle(height: 76, fontSize: 28))
            .disabled(salvo)

            chiudi(c)
        }
    }

    /// Chiusura: si tiene premuto 3 secondi.
    private func chiudi(_ c: Camminata) -> some View {
        ZStack(alignment: .leading) {
            Capsule().fill(.clear)
            GeometryReader { g in
                Capsule().fill(Palette.corallo).frame(width: max(68, g.size.width * tenuta))
                    .opacity(tenuta > 0 ? 1 : 0)
            }
            Text(tenuta > 0 ? "Tieni premuto…" : "Tieni premuto per chiudere")
                .font(Rubik.extrabold.size(18))
                .frame(maxWidth: .infinity)
        }
        .frame(height: 68)
        .overlay(Capsule().strokeBorder(Palette.inchiostro, lineWidth: 3))
        .contentShape(Capsule())
        .onLongPressGesture(minimumDuration: 3, maximumDistance: 40) {
            c.chiusa = .now
            try? db.save()
            UINotificationFeedbackGenerator().notificationOccurred(.success)
            esci()
        } onPressingChanged: { premuto in
            if premuto {
                withAnimation(.linear(duration: 3)) { tenuta = 1 }
            } else {
                withAnimation(.easeOut(duration: 0.2)) { tenuta = 0 }
            }
        }
        .accessibilityLabel("Chiudi il giro")
        .accessibilityHint("Tieni premuto tre secondi")
        .accessibilityAction { c.chiusa = .now; try? db.save(); esci() }
    }

    /// Ogni punto va su disco prima del timbro a schermo (R6).
    @MainActor
    private func segna(_ c: Camminata) async {
        salvo = true
        defer { salvo = false }
        let loc = await posizione.leggiUnaVolta()
        let p = Punto(ordine: c.punti.count, tipo: "checkpoint",
                      lat: loc?.coordinate.latitude, lon: loc?.coordinate.longitude,
                      precisione: loc?.horizontalAccuracy)
        db.insert(p)
        p.camminata = c
        do { try db.save() } catch { return }
        UIImpactFeedbackGenerator(style: .heavy).impactOccurred()
        withAnimation(.spring(response: 0.35, dampingFraction: 0.5)) {
            timbro = loc == nil ? "Salvato senza GPS" : "Segnato!"
        }
        try? await Task.sleep(for: .seconds(1.6))
        withAnimation(.easeOut) { timbro = nil }
    }
}
