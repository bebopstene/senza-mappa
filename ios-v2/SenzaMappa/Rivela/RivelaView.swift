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
        let r = risultato
        return ZStack {
            MappaGiro(camminata: camminata)
                .ignoresSafeArea()
            VStack(spacing: 10) {
                // tabellone in alto, come un punteggio a fine livello
                HStack(spacing: 10) {
                    VStack(alignment: .leading, spacing: 0) {
                        Text("\(r.totale)").font(Rubik.black.size(34)).monospacedDigit()
                        Text("punti").font(Rubik.bold.size(13))
                    }
                    .padding(.horizontal, 16).padding(.vertical, 8)
                    .background(RoundedRectangle(cornerRadius: 22).fill(Palette.acido))
                    .overlay(RoundedRectangle(cornerRadius: 22).strokeBorder(Palette.inchiostro, lineWidth: 3))
                    .rotationEffect(.degrees(-3))
                    VStack(alignment: .leading, spacing: 2) {
                        Text(Punteggio.km(r.metri)).font(Rubik.black.size(20))
                        Text(Punteggio.durata(r.durata)).font(Rubik.bold.size(15))
                    }
                    .padding(.horizontal, 14).padding(.vertical, 8)
                    .background(RoundedRectangle(cornerRadius: 22).fill(Palette.crema))
                    .overlay(RoundedRectangle(cornerRadius: 22).strokeBorder(Palette.inchiostro, lineWidth: 3))
                    Spacer()
                }
                .foregroundStyle(Palette.inchiostro)
                .padding(.top, 8)
                Spacer()
                VStack(alignment: .leading, spacing: 8) {
                    HStack(spacing: 14) {
                        Legenda(colore: Palette.corallo, testo: "Il vostro giro")
                        if !camminata.ottimaleCoordinate.isEmpty {
                            Legenda(colore: Palette.blu, testo: "Il più corto", tratteggio: true)
                        }
                    }
                    if let km = camminata.ottimaleMetri, km > 0, r.metri - km > 50 {
                        Text("+\(Punteggio.km(r.metri - km)) rispetto alla strada più corta")
                            .font(Rubik.bold.size(14))
                    }
                }
                .foregroundStyle(Palette.inchiostro)
                .padding(.vertical, 10).padding(.horizontal, 16)
                .background(RoundedRectangle(cornerRadius: 22).fill(Palette.crema))
                .overlay(RoundedRectangle(cornerRadius: 22).strokeBorder(Palette.inchiostro, lineWidth: 3))
                Button("Riepilogo") { vai(.riepilogo) }
                    .buttonStyle(BigButtonStyle())
            }
            .padding(.horizontal, 22)
            .padding(.bottom, 22)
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
            Group {
                if tratteggio {
                    Capsule()
                        .stroke(colore, style: StrokeStyle(lineWidth: 4, lineCap: .round, dash: [2, 7]))
                        .frame(width: 28, height: 4)
                } else {
                    Capsule().fill(colore)
                        .frame(width: 28, height: 8)
                        .overlay(Capsule().strokeBorder(Palette.inchiostro, lineWidth: 2))
                }
            }
            Text(testo).font(Rubik.bold.size(15))
        }
        .foregroundStyle(Palette.inchiostro)
    }
}

// MARK: - Mappa del giro

/// Mappa del giro in stile gioco, come nella v1: base spenta, il vostro percorso spesso con il bordo nero,
/// il più corto tratteggiato, e segnaposto ad adesivo (P, A, soste numerate, PERSI timbrato).
struct MappaGiro: View {
    let camminata: Camminata

    private var fatto: [CLLocationCoordinate2D] {
        if !camminata.percorsoCoordinate.isEmpty { return Mappe.coordinate(camminata.percorsoCoordinate) }
        return camminata.puntiOrdinati.compactMap { p in
            guard let la = p.lat, let lo = p.lon else { return nil }
            return CLLocationCoordinate2D(latitude: la, longitude: lo)
        }
    }

    /// Numero di ogni sosta nell'ordine del giro (1, 2, 3…).
    private var numeriSoste: [UUID: Int] {
        var n = 0
        var out: [UUID: Int] = [:]
        for p in camminata.puntiOrdinati where p.tipoPunto == .sosta {
            n += 1
            out[p.id] = n
        }
        return out
    }

    var body: some View {
        let numeri = numeriSoste
        let punti = camminata.puntiOrdinati.filter(\.haPosizione)
        Map(initialPosition: .automatic) {
            if !camminata.ottimaleCoordinate.isEmpty {
                let ottimale = Mappe.coordinate(camminata.ottimaleCoordinate)
                MapPolyline(coordinates: ottimale)
                    .stroke(.white, style: StrokeStyle(lineWidth: 8, lineCap: .round, lineJoin: .round))
                MapPolyline(coordinates: ottimale)
                    .stroke(Palette.blu, style: StrokeStyle(lineWidth: 4, lineCap: .round, lineJoin: .round, dash: [2, 9]))
            }
            if fatto.count >= 2 {
                MapPolyline(coordinates: fatto)
                    .stroke(Palette.inchiostro, style: StrokeStyle(lineWidth: 13, lineCap: .round, lineJoin: .round))
                MapPolyline(coordinates: fatto)
                    .stroke(Palette.corallo, style: StrokeStyle(lineWidth: 7, lineCap: .round, lineJoin: .round))
            }
            ForEach(punti) { p in
                Annotation("", coordinate: CLLocationCoordinate2D(latitude: p.lat!, longitude: p.lon!), anchor: .center) {
                    Segnaposto(punto: p, numero: numeri[p.id])
                }
                .annotationTitles(.hidden)
            }
        }
        .mapStyle(.standard(elevation: .flat, emphasis: .muted, pointsOfInterest: .excludingAll, showsTraffic: false))
    }
}

/// Segnaposto ad adesivo: bordo bianco spesso, contorno nero, lettere grosse.
struct Segnaposto: View {
    let punto: Punto
    var numero: Int?

    var body: some View {
        switch punto.tipoPunto {
        case .sosta: sosta
        case .partenza: lettera("P", fondo: Palette.inchiostro, testo: Palette.acido, lato: 40)
        case .arrivo: lettera("A", fondo: Palette.inchiostro, testo: Palette.senape, lato: 40)
        case .passante: lettera("?", fondo: .white, testo: Palette.inchiostro, lato: 30)
        case .indizio: lettera("!", fondo: Palette.lilla, testo: Palette.inchiostro, lato: 30)
        case .perso:
            Text("PERSI")
                .font(Rubik.black.size(15))
                .foregroundStyle(Palette.inchiostro)
                .padding(.horizontal, 10).padding(.vertical, 5)
                .background(Capsule().fill(Palette.rosa))
                .overlay(Capsule().strokeBorder(Palette.inchiostro, lineWidth: 2.5))
                .padding(3).background(Capsule().fill(.white))
                .rotationEffect(.degrees(-9))
        default:
            Circle().fill(.white)
                .overlay(Circle().strokeBorder(Palette.inchiostro, lineWidth: 3))
                .frame(width: 16, height: 16)
        }
    }

    /// Sosta: la foto se c'è, altrimenti la tazza, con il numero in un bollino.
    private var sosta: some View {
        Group {
            if let f = punto.foto, let img = UIImage(data: f) {
                Image(uiImage: img).resizable().scaledToFill()
            } else {
                ZStack {
                    Palette.corallo
                    Image(systemName: "cup.and.saucer.fill")
                        .font(.system(size: 20, weight: .bold))
                        .foregroundStyle(Palette.inchiostro)
                }
            }
        }
        .frame(width: 50, height: 50)
        .clipShape(RoundedRectangle(cornerRadius: 16))
        .overlay(RoundedRectangle(cornerRadius: 16).strokeBorder(Palette.inchiostro, lineWidth: 3))
        .padding(4)
        .background(RoundedRectangle(cornerRadius: 19).fill(.white))
        .overlay(alignment: .topTrailing) {
            if let numero {
                Text("\(numero)")
                    .font(Rubik.black.size(14))
                    .foregroundStyle(Palette.senape)
                    .frame(minWidth: 24, minHeight: 24)
                    .background(Circle().fill(Palette.inchiostro))
                    .overlay(Circle().strokeBorder(.white, lineWidth: 2))
                    .offset(x: 9, y: -9)
            }
        }
        .rotationEffect(.degrees(Double((numero ?? 0) % 2 == 0 ? 4 : -4)))
    }

    private func lettera(_ t: String, fondo: Color, testo: Color, lato: CGFloat) -> some View {
        Text(t)
            .font(Rubik.black.size(lato * 0.5))
            .foregroundStyle(testo)
            .frame(width: lato, height: lato)
            .background(Circle().fill(fondo))
            .overlay(Circle().strokeBorder(Palette.inchiostro, lineWidth: 3))
            .padding(3)
            .background(Circle().fill(.white))
    }
}
