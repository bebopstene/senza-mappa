import CoreLocation
import MapKit
import SwiftData
import SwiftUI

/// Flusso 6 (seconda metà) · Rivelazione: la mappa si accende, poi riepilogo, carta del giro e premiazione.
/// Si apre anche dall'archivio per rivedere un giro chiuso.
struct RivelaView: View {
    let id: UUID
    var fine: () -> Void
    @Query private var trovate: [Camminata]

    init(id: UUID, fine: @escaping () -> Void) {
        self.id = id
        self.fine = fine
        _trovate = Query(filter: #Predicate<Camminata> { $0.id == id })
    }

    var body: some View {
        if let c = trovate.first {
            Rivelazione(camminata: c, fine: fine)
        } else {
            Screen(bg: Palette.crema) {
                Spacer()
                Titolo("Giro\nsparito", size: 44, align: .center)
                Spacer()
                Button("Torna a casa", action: fine).buttonStyle(BigButtonStyle())
            }
        }
    }
}

struct Rivelazione: View {
    let camminata: Camminata
    var fine: () -> Void

    enum Passo { case attesa, mappa, riepilogo }
    @State private var passo: Passo
    @State private var calcolo = false
    @State private var carta = false
    @State private var premiazione = false
    @AppStorage(Premium.chiave) private var premium = false
    @EnvironmentObject private var rete: Rete
    @Environment(\.modelContext) private var db

    init(camminata: Camminata, fine: @escaping () -> Void) {
        self.camminata = camminata
        self.fine = fine
        // dall'archivio (percorso già calcolato) si va dritti al riepilogo
        _passo = State(initialValue: camminata.percorsoMetri == nil ? .attesa : .riepilogo)
    }

    private var risultato: Punteggio.Risultato { Punteggio.calcola(camminata) }

    var body: some View {
        ZStack {
            switch passo {
            case .attesa: attesa
            case .mappa: mappa
            case .riepilogo: riepilogo
            }
        }
        .task { await calcolaSeServe() }
        .onChange(of: rete.online) { _, online in
            if online { Task { await calcolaSeServe() } }
        }
        .sheet(isPresented: $carta) { CartaSheet(camminata: camminata) }
        .sheet(isPresented: $premiazione) { PremiazioneSheet(camminata: camminata) }
    }

    @MainActor
    private func calcolaSeServe() async {
        guard camminata.percorsoMetri == nil, rete.online, !calcolo else { return }
        calcolo = true
        await Mappe.calcolaPercorsi(camminata, db: db)
        calcolo = false
    }

    private func vai(_ p: Passo) {
        withAnimation(.spring(response: 0.6, dampingFraction: 0.85)) { passo = p }
    }

    // MARK: - Ecco dove siete stati

    private var attesa: some View {
        Screen(bg: Palette.blu, ink: Palette.crema, spacing: 16) {
            Spacer()
            Stella(text: "Fine!", fill: Palette.acido, size: 200, fontSize: 52, angle: -8)
            Titolo("Ecco dove\nsiete stati", size: 50, align: .center)
            Paragrafo(rete.online
                      ? (calcolo ? "Calcolo il percorso a piedi…" : "Il vostro giro e quello più corto, uno sopra l'altro.")
                      : "Niente rete: punti e statistiche subito. Il percorso a piedi lo calcoliamo quando torna.",
                      size: 18, align: .center)
            Spacer()
            Button("Rivela") { vai(.mappa) }
                .buttonStyle(BigButtonStyle(fill: Palette.acido, ink: Palette.inchiostro, height: 80, fontSize: 30))
            if !rete.online {
                Button("Vedi il riepilogo") { vai(.riepilogo) }
                    .buttonStyle(TextLinkStyle(ink: Palette.crema))
            }
        }
    }

    // MARK: - Mappa

    private var mappa: some View {
        ZStack(alignment: .bottom) {
            MappaGiro(camminata: camminata)
                .ignoresSafeArea()
            VStack(spacing: 10) {
                HStack(spacing: 14) {
                    Legenda(colore: Palette.corallo, testo: "Il vostro giro")
                    if !camminata.ottimaleCoordinate.isEmpty {
                        Legenda(colore: Palette.blu, testo: "Il più corto", tratteggio: true)
                    }
                }
                .padding(.vertical, 10).padding(.horizontal, 16)
                .background(Capsule().fill(Palette.crema))
                Button("Riepilogo") { vai(.riepilogo) }
                    .buttonStyle(BigButtonStyle())
            }
            .padding(22)
        }
    }

    // MARK: - Riepilogo

    private var riepilogo: some View {
        let r = risultato
        return ScrollView {
            VStack(spacing: 14) {
                HStack {
                    Occhiello(camminata.nome)
                    Spacer()
                    Button("Fine", action: fine).buttonStyle(TextLinkStyle())
                }
                Titolo("\(r.totale) punti", size: 64, align: .center)
                Paragrafo("\(Punteggio.km(r.metri)) · \(Punteggio.durata(r.durata))"
                          + (camminata.percorsoMetri == nil ? " · km in linea d'aria" : ""),
                          size: 19, weight: .bold, align: .center)
                Paragrafo("\(r.checkpoint) checkpoint · \(r.soste) soste"
                          + (r.mappe > 0 ? " · \(r.mappe) \(r.mappe == 1 ? "mappa" : "mappe")" : ""),
                          size: 17, align: .center)

                VStack(spacing: 0) {
                    ForEach(r.righe.filter { $0.quantita != "0" && $0.quantita != "0,0 km" }) { riga in
                        HStack {
                            Text(riga.voce).font(Rubik.bold.size(17))
                            Spacer()
                            Text(riga.quantita).font(Rubik.medium.size(16))
                            Text(riga.punti > 0 ? "+\(riga.punti)" : "\(riga.punti)")
                                .font(Rubik.black.size(18))
                                .frame(minWidth: 52, alignment: .trailing)
                        }
                        .padding(.vertical, 12)
                        .overlay(alignment: .bottom) { Rectangle().fill(Palette.inchiostro.opacity(0.12)).frame(height: 1) }
                    }
                }
                .padding(.horizontal, 18).padding(.vertical, 6)
                .background(RoundedRectangle(cornerRadius: 26).fill(Palette.crema))

                if let km = camminata.ottimaleMetri, km > 0 {
                    let extra = r.metri - km
                    Paragrafo(extra > 50
                              ? "Avete fatto \(Punteggio.km(extra)) in più della strada più corta. Ben fatto: era il punto."
                              : "Avete preso quasi la strada più corta. Sicuri di non aver sbirciato?",
                              size: 16, align: .center)
                }

                Button("La vostra carta") { carta = true }
                    .buttonStyle(BigButtonStyle(fill: Palette.corallo, ink: Palette.inchiostro))
                Button("Guarda il percorso") { vai(.mappa) }
                    .buttonStyle(BigButtonStyle())
                if !camminata.amici.isEmpty {
                    Button(premium ? "Premiazione" : "Premiazione · Pro") { premiazione = true }
                        .buttonStyle(BigButtonStyle(fill: Palette.lilla, ink: Palette.inchiostro, fontSize: 20))
                        .disabled(!premium)
                        .opacity(premium ? 1 : 0.55)
                }
                if !premium {
                    Paragrafo("Badge, statistiche e premiazione sono premium.", size: 15, align: .center)
                }
            }
            .padding(22)
        }
        .foregroundStyle(Palette.inchiostro)
        .background(Palette.acido.ignoresSafeArea())
    }
}

struct Legenda: View {
    let colore: Color
    let testo: String
    var tratteggio = false

    var body: some View {
        HStack(spacing: 6) {
            Capsule()
                .stroke(colore, style: StrokeStyle(lineWidth: 4, lineCap: .round, dash: tratteggio ? [4, 5] : []))
                .frame(width: 26, height: 4)
            Text(testo).font(Rubik.bold.size(15))
        }
        .foregroundStyle(Palette.inchiostro)
    }
}

// MARK: - Mappa del giro

/// Il giro vero (corallo), il percorso più corto (blu tratteggiato) e i punti, nel posto dove li avete segnati.
struct MappaGiro: View {
    let camminata: Camminata

    private var fatto: [CLLocationCoordinate2D] {
        if !camminata.percorsoCoordinate.isEmpty { return Mappe.coordinate(camminata.percorsoCoordinate) }
        return camminata.puntiOrdinati.compactMap { p in
            guard let la = p.lat, let lo = p.lon else { return nil }
            return CLLocationCoordinate2D(latitude: la, longitude: lo)
        }
    }

    var body: some View {
        Map(initialPosition: .automatic) {
            if !camminata.ottimaleCoordinate.isEmpty {
                MapPolyline(coordinates: Mappe.coordinate(camminata.ottimaleCoordinate))
                    .stroke(Palette.blu, style: StrokeStyle(lineWidth: 5, lineCap: .round, dash: [6, 8]))
            }
            if fatto.count >= 2 {
                MapPolyline(coordinates: fatto)
                    .stroke(Palette.corallo, style: StrokeStyle(lineWidth: 7, lineCap: .round, lineJoin: .round))
            }
            ForEach(camminata.puntiOrdinati.filter(\.haPosizione)) { p in
                Annotation(etichetta(p), coordinate: CLLocationCoordinate2D(latitude: p.lat!, longitude: p.lon!)) {
                    Segnaposto(punto: p)
                }
            }
        }
        .mapStyle(.standard(pointsOfInterest: .excludingAll))
    }

    private func etichetta(_ p: Punto) -> String {
        switch p.tipoPunto {
        case .partenza: return "Partenza"
        case .arrivo: return "Arrivo"
        case .sosta: return p.nomePosto ?? "Sosta"
        default: return ""
        }
    }
}

struct Segnaposto: View {
    let punto: Punto

    var body: some View {
        switch punto.tipoPunto {
        case .sosta:
            if let f = punto.foto, let img = UIImage(data: f) {
                Image(uiImage: img).resizable().scaledToFill()
                    .frame(width: 54, height: 54)
                    .clipShape(RoundedRectangle(cornerRadius: 14))
                    .overlay(RoundedRectangle(cornerRadius: 14).strokeBorder(.white, lineWidth: 3))
            } else {
                pallino(Palette.corallo, simbolo: "cup.and.saucer.fill", lato: 34)
            }
        case .partenza: pallino(Palette.acido, simbolo: "flag.fill", lato: 34)
        case .arrivo: pallino(Palette.senape, simbolo: "flag.checkered", lato: 34)
        case .passante: pallino(Palette.crema, simbolo: "bubble.left.fill", lato: 28)
        case .perso: pallino(Palette.rosa, simbolo: "map.fill", lato: 28)
        case .indizio: pallino(Palette.lilla, simbolo: "lightbulb.fill", lato: 28)
        default: pallino(Palette.inchiostro, simbolo: nil, lato: 16)
        }
    }

    private func pallino(_ c: Color, simbolo: String?, lato: CGFloat) -> some View {
        ZStack {
            Circle().fill(c)
            Circle().strokeBorder(.white, lineWidth: 3)
            if let simbolo {
                Image(systemName: simbolo)
                    .font(.system(size: lato * 0.42, weight: .bold))
                    .foregroundStyle(c == Palette.inchiostro ? Palette.crema : Palette.inchiostro)
            }
        }
        .frame(width: lato, height: lato)
    }
}
