import CoreLocation
import SwiftData
import SwiftUI
import UIKit

/// Flusso 6 (prima metà) · Chiudere è protetto da una pressione lunga di 3 s, e basta.
/// Dal QA del 13/12: niente "Siete arrivati?" né Riapri da 10 s, si va dritti alla rivelazione.
/// La posizione si legge mentre tieni premuto, così alla fine dei 3 s è già pronta.
struct ChiusuraFlow: View {
    @Bindable var camminata: Camminata
    var annulla: () -> Void
    var chiusa: () -> Void

    @State private var carica: CGFloat = 0
    @State private var lettura: Task<CLLocation?, Never>?
    @State private var salvo = false

    @EnvironmentObject private var posizione: Posizione
    @Environment(\.modelContext) private var db

    /// Entro questa distanza dall'arrivo scelto, il punto conta come "arrivo scelto".
    private let vicinoArrivo: Double = 150

    var body: some View {
        ZStack {
            Palette.inchiostro.opacity(0.6).ignoresSafeArea()
                .onTapGesture { if !salvo { lascia(); annulla() } }
            pannello
        }
    }

    private var pannello: some View {
        VStack(spacing: 14) {
            Titolo("Chiudere\nil giro?", size: 44, align: .center)
            Paragrafo("Tieni premuto 3 secondi. Lasci e non succede niente.", size: 17, align: .center)
            ZStack(alignment: .leading) {
                GeometryReader { g in
                    Capsule().fill(Palette.corallo).frame(width: max(0, g.size.width * carica))
                }
                Group {
                    if salvo {
                        HStack(spacing: 10) { ProgressView().tint(Palette.inchiostro); Text("Chiudo…") }
                    } else {
                        Text(carica > 0 ? "Tieni…" : "Tieni premuto per chiudere")
                    }
                }
                .font(Rubik.extrabold.size(19))
                .frame(maxWidth: .infinity)
            }
            .frame(height: 76)
            .clipShape(Capsule())
            .overlay(Capsule().strokeBorder(Palette.inchiostro, lineWidth: 3))
            .contentShape(Capsule())
            .onLongPressGesture(minimumDuration: 3, maximumDistance: 40) {
                UINotificationFeedbackGenerator().notificationOccurred(.success)
                avviaChiusura()
            } onPressingChanged: { giu in
                guard !salvo else { return }
                if giu {
                    UIImpactFeedbackGenerator(style: .light).impactOccurred()
                    withAnimation(.linear(duration: 3)) { carica = 1 }
                    // al massimo 4 s: al rilascio dopo 3 s resta al più 1 s di attesa
                    lettura = Task { await posizione.leggi(maxSecondi: 4) }
                } else {
                    lascia()
                }
            }
            .disabled(salvo)
            .accessibilityLabel("Chiudi il giro")
            .accessibilityHint("Tieni premuto tre secondi")
            .accessibilityAction { avviaChiusura() }
            Button("Continua a camminare") { lascia(); annulla() }
                .buttonStyle(TextLinkStyle())
                .disabled(salvo)
        }
        .padding(24)
        .foregroundStyle(Palette.inchiostro)
        .background(RoundedRectangle(cornerRadius: 32).fill(Palette.crema))
        .padding(.horizontal, 22)
    }

    /// Rilascio prima dei 3 s: si svuota la barra e si ferma la lettura.
    private func lascia() {
        guard !salvo else { return }
        lettura?.cancel()
        lettura = nil
        posizione.annulla()
        withAnimation(.easeOut(duration: 0.2)) { carica = 0 }
    }

    /// Segna subito "sto chiudendo": il rilascio del dito, che arriva dopo, non deve fermare la lettura.
    private func avviaChiusura() {
        guard !salvo else { return }
        salvo = true
        let inCorso = lettura
        lettura = nil
        Task { await chiudi(inCorso) }
    }

    /// Salva il punto d'arrivo e la chiusura su disco (R6), poi apre subito la rivelazione.
    @MainActor
    private func chiudi(_ inCorso: Task<CLLocation?, Never>?) async {
        let loc: CLLocation?
        if let inCorso { loc = await inCorso.value } else { loc = await posizione.leggi(maxSecondi: 4) }

        let p = Punto(ordine: camminata.punti.count, tipo: .arrivo,
                      lat: loc?.coordinate.latitude, lon: loc?.coordinate.longitude, precisione: loc?.horizontalAccuracy)
        var allArrivo = false
        if let la = camminata.arrivoLat, let lo = camminata.arrivoLon {
            let arrivo = CLLocation(latitude: la, longitude: lo)
            if let loc { allArrivo = loc.distance(from: arrivo) <= vicinoArrivo }
        }
        p.testo = allArrivo ? "arrivo scelto" : "chiuso dove eravamo"
        db.insert(p)
        p.camminata = camminata
        camminata.chiusa = .now
        do { try db.save() } catch {
            salvo = false
            return
        }
        Promemoria.ferma()
        UIApplication.shared.isIdleTimerDisabled = false
        chiusa()
    }
}
