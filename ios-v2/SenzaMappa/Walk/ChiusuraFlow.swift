import CoreLocation
import SwiftData
import SwiftUI
import UIKit

/// Flusso 6 (prima metà) · Chiudere è protetto: si tiene premuto 3 s, poi "Siete arrivati?",
/// poi 10 secondi per riaprire. Solo dopo si vede la mappa.
struct ChiusuraFlow: View {
    @Bindable var camminata: Camminata
    var annulla: () -> Void
    var chiusa: () -> Void

    enum Passo { case tieni, arrivati, chiuso }
    @State private var passo: Passo = .tieni
    @State private var carica: CGFloat = 0
    @State private var salvo = false
    @State private var chiusoAlle: Date?
    @State private var puntoArrivo: UUID?

    @EnvironmentObject private var posizione: Posizione
    @Environment(\.modelContext) private var db

    var body: some View {
        ZStack {
            Palette.inchiostro.opacity(passo == .chiuso ? 0.85 : 0.6).ignoresSafeArea()
                .onTapGesture { if passo == .tieni { annulla() } }
            switch passo {
            case .tieni: tieni
            case .arrivati: arrivati
            case .chiuso: chiuso
            }
        }
    }

    // MARK: - Tieni premuto

    private var tieni: some View {
        VStack(spacing: 14) {
            Titolo("Chiudere\nil giro?", size: 44, align: .center)
            Paragrafo("Tieni premuto 3 secondi. Lasci e non succede niente.", size: 17, align: .center)
            ZStack(alignment: .leading) {
                GeometryReader { g in
                    Capsule().fill(Palette.corallo).frame(width: max(0, g.size.width * carica))
                }
                Text(carica > 0 ? "Tieni…" : "Tieni premuto per chiudere")
                    .font(Rubik.extrabold.size(19))
                    .frame(maxWidth: .infinity)
            }
            .frame(height: 76)
            .clipShape(Capsule())
            .overlay(Capsule().strokeBorder(Palette.inchiostro, lineWidth: 3))
            .contentShape(Capsule())
            .onLongPressGesture(minimumDuration: 3, maximumDistance: 40) {
                UINotificationFeedbackGenerator().notificationOccurred(.success)
                withAnimation(.spring(response: 0.4, dampingFraction: 0.85)) { passo = .arrivati }
            } onPressingChanged: { giu in
                if giu {
                    UIImpactFeedbackGenerator(style: .light).impactOccurred()
                    withAnimation(.linear(duration: 3)) { carica = 1 }
                } else if passo == .tieni {
                    withAnimation(.easeOut(duration: 0.2)) { carica = 0 }
                }
            }
            .accessibilityLabel("Chiudi il giro")
            .accessibilityHint("Tieni premuto tre secondi")
            .accessibilityAction { passo = .arrivati }
            Button("Continua a camminare", action: annulla)
                .buttonStyle(TextLinkStyle())
        }
        .padding(24)
        .foregroundStyle(Palette.inchiostro)
        .background(RoundedRectangle(cornerRadius: 32).fill(Palette.crema))
        .padding(.horizontal, 22)
    }

    // MARK: - Siete arrivati?

    private var arrivati: some View {
        VStack(spacing: 14) {
            Arcano.viandante(occhi: .grandi, bocca: .ghigno).frame(width: 120)
            Titolo(camminata.arrivo.isEmpty ? "Siete\narrivati?" : "Siete arrivati\na \(camminata.arrivo)?",
                   size: 34, align: .center)
            Paragrafo("L'arrivo che avevi scelto.", size: 16, align: .center)
            Button {
                Task { await chiudi(arrivati: true) }
            } label: {
                if salvo { ProgressView().tint(Palette.crema) } else { Text("Sì, siamo qui") }
            }
            .buttonStyle(BigButtonStyle(fontSize: 20, uppercase: false))
            .disabled(salvo)
            Button("No, chiudi dove siamo") { Task { await chiudi(arrivati: false) } }
                .buttonStyle(BigButtonStyle(fill: .clear, ink: Palette.inchiostro, fontSize: 19,
                                            uppercase: false, outline: Palette.inchiostro))
                .disabled(salvo)
            Button("Continua a camminare", action: annulla)
                .buttonStyle(TextLinkStyle())
                .disabled(salvo)
        }
        .padding(24)
        .foregroundStyle(Palette.inchiostro)
        .background(RoundedRectangle(cornerRadius: 32).fill(Palette.senape))
        .padding(.horizontal, 22)
    }

    /// Salva il punto d'arrivo e la chiusura su disco, poi mostra "Chiuso" con Riapri 10 s.
    @MainActor
    private func chiudi(arrivati: Bool) async {
        salvo = true
        defer { salvo = false }
        let loc = await posizione.leggi(maxSecondi: 8)
        let p = Punto(ordine: camminata.punti.count, tipo: .arrivo,
                      lat: loc?.coordinate.latitude, lon: loc?.coordinate.longitude, precisione: loc?.horizontalAccuracy)
        if loc == nil, arrivati, let la = camminata.arrivoLat, let lo = camminata.arrivoLon {
            // niente GPS ma siete all'arrivo scelto: vale la sua posizione
            p.lat = la
            p.lon = lo
        }
        p.testo = arrivati ? "arrivo scelto" : "chiuso dove eravamo"
        db.insert(p)
        p.camminata = camminata
        camminata.chiusa = .now
        do { try db.save() } catch { return }
        puntoArrivo = p.id
        Promemoria.ferma()
        UIApplication.shared.isIdleTimerDisabled = false
        chiusoAlle = .now
        withAnimation(.spring(response: 0.4, dampingFraction: 0.7)) { passo = .chiuso }
    }

    // MARK: - Chiuso · Riapri 10 s

    private var chiuso: some View {
        VStack(spacing: 18) {
            Spacer()
            Timbro(titolo: "Chiuso", sotto: "Giro salvato. Tra poco si vede tutto.", fill: Palette.acido)
            Spacer()
            if let chiusoAlle {
                BarraAnnulla(testo: "Chiuso", azione: "Riapri", secondi: 10, iniziata: chiusoAlle) { riapri() }
                    .padding(.horizontal, 16)
                    .padding(.bottom, 12)
                    .task {
                        try? await Task.sleep(for: .seconds(10))
                        if passo == .chiuso { chiusa() }
                    }
            }
        }
    }

    private func riapri() {
        if let id = puntoArrivo, let p = camminata.punti.first(where: { $0.id == id }) {
            db.delete(p)
        }
        camminata.chiusa = nil
        try? db.save()
        Task { await Promemoria.programma(per: camminata) }
        UIApplication.shared.isIdleTimerDisabled = camminata.schermoAcceso
        passo = .tieni
        carica = 0
        annulla()
    }
}
