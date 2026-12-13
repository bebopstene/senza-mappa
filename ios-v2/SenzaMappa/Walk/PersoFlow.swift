import CoreLocation
import MapKit
import SwiftData
import SwiftUI
import UIKit

/// Flusso 5 · Mi sono perso. Una via d'uscita che costa, detta prima del tap.
/// Ordine delle uscite, dalla più nobile: passante (0), indizio a parole (−5, premium), mappa 30 s (−15).
/// "Sono in difficoltà" dà la mappa gratis e lascia il giro aperto. Senza rete niente mappa e niente penalità.
struct PersoFlow: View {
    let camminata: Camminata
    var chiudi: () -> Void
    var premium: () -> Void

    enum Passo { case scelta, passante, confermaMappa, mappa, dopoMappa, senzaRete, difficolta, mappaLibera, indizio }
    @State private var passo: Passo = .scelta
    @AppStorage(Premium.chiave) private var isPremium = false
    @EnvironmentObject private var rete: Rete
    @EnvironmentObject private var posizione: Posizione
    @Environment(\.modelContext) private var db

    private var indiziUsati: Int { camminata.punti.filter { $0.tipoPunto == .indizio }.count }

    var body: some View {
        Group {
            switch passo {
            case .scelta: scelta
            case .passante:
                PassanteSheet(camminata: camminata) { _ in chiudi() }
            case .confermaMappa: confermaMappa
            case .mappa:
                MappaTrenta(fine: { vai(.dopoMappa) })
            case .dopoMappa: dopoMappa
            case .senzaRete: senzaRete
            case .difficolta: difficolta
            case .mappaLibera:
                MappaLibera(fine: { vai(.difficolta) })
            case .indizio:
                IndizioView(camminata: camminata, usati: indiziUsati,
                            mappa: { vai(rete.online ? .confermaMappa : .senzaRete) },
                            fine: chiudi)
            }
        }
        .presentationDetents([.large])
        .presentationCornerRadius(32)
        .interactiveDismissDisabled(passo == .mappa)
    }

    private func vai(_ p: Passo) {
        withAnimation(.spring(response: 0.4, dampingFraction: 0.9)) { passo = p }
    }

    // MARK: - Scelta

    private var scelta: some View {
        Screen(bg: Palette.rosa, spacing: 12) {
            HStack {
                Occhiello("Mi sono perso")
                Spacer()
                Button("Chiudi", action: chiudi).buttonStyle(TextLinkStyle())
            }
            .padding(.top, 10)
            Arcano.passante(corpo: Palette.senape, occhi: .grandi).frame(width: 120)
            Titolo("Chiedi a\nun umano.", size: 48, align: .center)
            Uscita(titolo: "Ho chiesto a un passante", sotto: "Il modo più nobile", costo: "0", fill: Palette.crema) {
                vai(.passante)
            }
            Uscita(titolo: "Indizio a parole",
                   sotto: isPremium ? "Al massimo 3 a giro · ne hai usati \(indiziUsati)" : "Premium · al massimo 3 a giro",
                   costo: "\(Punteggio.indizio)", fill: Palette.lilla) {
                if !isPremium { premium() } else if !rete.online { vai(.senzaRete) } else { vai(.indizio) }
            }
            Uscita(titolo: "Mappa per 30 secondi", sotto: "Poi torna il buio", costo: "\(Punteggio.perso)",
                   fill: Palette.corallo) {
                vai(rete.online ? .confermaMappa : .senzaRete)
            }
            Spacer(minLength: 0)
            Button("Sono in difficoltà") { vai(.difficolta) }
                .buttonStyle(BigButtonStyle(fill: .clear, ink: Palette.inchiostro, fontSize: 20,
                                            uppercase: false, outline: Palette.inchiostro))
        }
    }

    // MARK: - Mappa 30 s

    private var confermaMappa: some View {
        Screen(bg: Palette.corallo, spacing: 14) {
            Spacer()
            Stella(text: "−15", fill: Palette.crema, size: 150, fontSize: 44, angle: -10)
            Titolo("Vuoi la\nmappa?", size: 54, align: .center)
            Paragrafo("30 secondi, con la tua posizione. Costa 15 punti. Il timer del giro non si ferma.", size: 18, align: .center)
            Spacer()
            Button("Sì, mostrami la mappa (−15)") {
                Task {
                    await segnaPenalita()
                    vai(.mappa)
                }
            }
            .buttonStyle(BigButtonStyle(fontSize: 19, uppercase: false))
            Button("No, ce la faccio") { vai(.scelta) }
                .buttonStyle(TextLinkStyle())
        }
    }

    /// La penalità si salva prima di mostrare la mappa (R6).
    @MainActor
    private func segnaPenalita() async {
        let loc = await posizione.leggi(maxSecondi: 5)
        let p = Punto(ordine: camminata.punti.count, tipo: .perso,
                      lat: loc?.coordinate.latitude, lon: loc?.coordinate.longitude, precisione: loc?.horizontalAccuracy)
        db.insert(p)
        p.camminata = camminata
        try? db.save()
    }

    private var dopoMappa: some View {
        Screen(bg: Palette.senape, grain: true, spacing: 14) {
            Spacer()
            Stella(text: "−15", fill: Palette.corallo, size: 170, fontSize: 50, angle: 8)
            Titolo("Mappa\nchiusa", size: 54, align: .center)
            Paragrafo("Il timer non si è mai fermato. Di nuovo alla cieca.", size: 18, align: .center)
            Spacer()
            Button("Si riparte", action: chiudi).buttonStyle(BigButtonStyle())
        }
    }

    private var senzaRete: some View {
        Screen(bg: Palette.crema, grain: true, spacing: 14) {
            Spacer()
            Arcano.viandante(occhi: .tondi, bocca: .piatta).frame(width: 150)
            Titolo("Mappa non\ndisponibile", size: 44, align: .center)
            Paragrafo("Nessuna rete. Niente mappa, niente indizio, niente penalità.", size: 18, align: .center)
            Spacer()
            Button("Riprova") { vai(rete.online ? .scelta : .senzaRete) }
                .buttonStyle(BigButtonStyle())
            Button("Chiedi a un passante") { vai(.passante) }
                .buttonStyle(TextLinkStyle())
        }
    }

    // MARK: - Sono in difficoltà

    private var difficolta: some View {
        Screen(bg: Palette.blu, ink: Palette.crema, spacing: 14) {
            HStack {
                Button { vai(.scelta) } label: {
                    Image(systemName: "chevron.left").font(.system(size: 17, weight: .heavy))
                        .frame(width: 44, height: 44).background(Circle().fill(Palette.crema.opacity(0.15)))
                }
                .accessibilityLabel("Indietro")
                Occhiello("Sono in difficoltà")
                Spacer()
            }
            .padding(.top, 10)
            Spacer(minLength: 0)
            Titolo("Prima\ntu, poi\nil gioco.", size: 50, align: .center)
            Paragrafo("Mappa senza penalità, finché serve. Il giro resta aperto.", size: 18, align: .center)
            Spacer(minLength: 0)
            Button("Mostra la mappa") {
                Task {
                    await segnaDifficolta()
                    vai(.mappaLibera)
                }
            }
            .buttonStyle(BigButtonStyle(fill: Palette.acido, ink: Palette.inchiostro, fontSize: 20, uppercase: false))
            CondividiPosizione()
            Link(destination: URL(string: "tel:112")!) {
                Text("Chiama il 112")
                    .font(Rubik.extrabold.size(20))
                    .frame(maxWidth: .infinity).frame(height: 68)
                    .background(Capsule().fill(Palette.corallo))
                    .foregroundStyle(Palette.inchiostro)
            }
            Button("Sto bene, torno al giro", action: chiudi)
                .buttonStyle(TextLinkStyle(ink: Palette.crema))
        }
    }

    @MainActor
    private func segnaDifficolta() async {
        // resta traccia che la mappa è stata aperta, senza punti tolti
        guard !camminata.punti.contains(where: { $0.tipoPunto == .difficolta && Date.now.timeIntervalSince($0.quando) < 600 }) else { return }
        let p = Punto(ordine: camminata.punti.count, tipo: .difficolta, lat: nil, lon: nil, precisione: nil)
        db.insert(p)
        p.camminata = camminata
        try? db.save()
    }
}

/// Uscita del "Mi sono perso", con il costo scritto prima del tap.
struct Uscita: View {
    let titolo: String
    let sotto: String
    let costo: String
    let fill: Color
    let azione: () -> Void

    var body: some View {
        Button(action: azione) {
            HStack(spacing: 10) {
                VStack(alignment: .leading, spacing: 2) {
                    Text(titolo).font(Rubik.extrabold.size(19))
                    Text(sotto).font(Rubik.medium.size(15))
                }
                Spacer()
                Text(costo)
                    .font(Rubik.black.size(22))
                    .frame(minWidth: 52, minHeight: 52)
                    .background(Circle().fill(Palette.inchiostro))
                    .foregroundStyle(Palette.crema)
            }
            .padding(.vertical, 12).padding(.leading, 18).padding(.trailing, 12)
            .background(RoundedRectangle(cornerRadius: 26).fill(fill))
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .accessibilityLabel("\(titolo), \(sotto), costa \(costo) punti")
    }
}

// MARK: - Mappa 30 secondi

/// La mappa con la tua posizione resta aperta finché tieni premuto, al massimo 30 secondi. Lasci e si chiude.
struct MappaTrenta: View {
    var fine: () -> Void
    @State private var premuto = false
    @State private var iniziata: Date?
    @State private var camera: MapCameraPosition = .userLocation(fallback: .automatic)
    private let durata: Double = 30

    var body: some View {
        ZStack(alignment: .bottom) {
            Map(position: $camera) {
                UserAnnotation()
            }
            .mapStyle(.standard(pointsOfInterest: .excludingAll))
            .opacity(premuto ? 1 : 0)
            .ignoresSafeArea()

            if !premuto {
                Palette.inchiostro.ignoresSafeArea()
                VStack(spacing: 10) {
                    Titolo("Tieni premuto", size: 40, align: .center)
                    Paragrafo("La mappa resta finché tieni il dito giù. Lasci e si chiude.", size: 17, align: .center)
                }
                .foregroundStyle(Palette.crema)
                .padding(30)
                .frame(maxHeight: .infinity)
            }

            TimelineView(.periodic(from: .now, by: 0.5)) { ctx in
                let restano = iniziata.map { max(0, durata - ctx.date.timeIntervalSince($0)) } ?? durata
                Text(premuto ? "Lasci e si chiude · 0:\(String(format: "%02d", Int(restano.rounded(.up))))"
                             : "Tieni premuto qui")
                    .font(Rubik.extrabold.size(19))
                    .frame(maxWidth: .infinity).frame(height: 76)
                    .background(Capsule().fill(Palette.acido))
                    .foregroundStyle(Palette.inchiostro)
                    .onChange(of: restano <= 0) { _, scaduto in
                        if scaduto { fine() }
                    }
            }
            .padding(.horizontal, 22)
            .padding(.bottom, 20)
            .onLongPressGesture(minimumDuration: durata, maximumDistance: 60) {
                fine()
            } onPressingChanged: { giu in
                if giu {
                    if iniziata == nil { iniziata = .now }
                    withAnimation(.easeOut(duration: 0.2)) { premuto = true }
                    UIImpactFeedbackGenerator(style: .medium).impactOccurred()
                } else if iniziata != nil {
                    premuto = false
                    fine()
                }
            }
            .accessibilityLabel("Tieni premuto per vedere la mappa")
            .accessibilityAction { fine() }
        }
    }
}

/// Mappa senza penalità per chi è in difficoltà: nessun timer.
struct MappaLibera: View {
    var fine: () -> Void
    @State private var camera: MapCameraPosition = .userLocation(fallback: .automatic)

    var body: some View {
        ZStack(alignment: .bottom) {
            Map(position: $camera) { UserAnnotation() }
                .mapControls { MapUserLocationButton() }
                .ignoresSafeArea()
            Button("Chiudi la mappa", action: fine)
                .buttonStyle(BigButtonStyle())
                .padding(22)
        }
    }
}

/// Condivide un link di Apple Maps con la posizione di adesso.
struct CondividiPosizione: View {
    @EnvironmentObject private var posizione: Posizione
    @State private var link: URL?
    @State private var cerco = false

    var body: some View {
        Group {
            if let link {
                ShareLink(item: link, message: Text("Sono qui. Mi date una mano?")) {
                    etichetta("Condividi la mia posizione")
                }
            } else {
                Button {
                    Task {
                        cerco = true
                        if let l = await posizione.leggi(maxSecondi: 8) {
                            link = URL(string: "https://maps.apple.com/?ll=\(l.coordinate.latitude),\(l.coordinate.longitude)&q=Sono%20qui")
                        }
                        cerco = false
                    }
                } label: {
                    etichetta(cerco ? "Cerco la posizione…" : "Prepara la mia posizione")
                }
                .disabled(cerco)
            }
        }
    }

    private func etichetta(_ t: String) -> some View {
        Text(t)
            .font(Rubik.extrabold.size(20))
            .frame(maxWidth: .infinity).frame(height: 68)
            .background(Capsule().fill(Palette.crema))
            .foregroundStyle(Palette.inchiostro)
    }
}
