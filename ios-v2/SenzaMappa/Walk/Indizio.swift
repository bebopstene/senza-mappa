import CoreLocation
import MapKit
import SwiftData
import SwiftUI

/// Flusso 5b · Indizio a parole (premium). Un gradino tra il passante e la mappa: −5, massimo 3 a giro.
/// Niente mappe, frecce, distanze o nomi di vie.
/// Per ora gli indizi li scrive l'app con regole semplici (più vicini o più lontani, davanti o alle spalle,
/// un posto riconoscibile vicino all'arrivo). Un'AI vera richiede un server: vedi docs/handoff.
struct IndizioView: View {
    let camminata: Camminata
    let usati: Int
    var mappa: () -> Void
    var fine: () -> Void

    @EnvironmentObject private var posizione: Posizione
    @Environment(\.modelContext) private var db
    @State private var visto = ""
    @State private var indizio: String?
    @State private var numero = 0
    @State private var cerco = false

    private var restano: Int { max(0, 3 - usati) }

    var body: some View {
        Screen(bg: Palette.lilla, spacing: 14) {
            HStack {
                Occhiello(indizio == nil ? "Indizio a parole · −5" : "Indizio \(numero) di 3")
                Spacer()
                Button("Chiudi", action: fine).buttonStyle(TextLinkStyle())
            }
            .padding(.top, 10)

            if let indizio {
                Spacer(minLength: 0)
                Arcano.corridora(corpo: Palette.acido, occhi: .grandi).frame(width: 130)
                Text("“\(indizio)”")
                    .font(Rubik.extrabold.size(26))
                    .multilineTextAlignment(.center)
                    .padding(20)
                    .frame(maxWidth: .infinity)
                    .background(RoundedRectangle(cornerRadius: 28).fill(Palette.crema))
                Spacer(minLength: 0)
                Button("Grazie, andiamo", action: fine).buttonStyle(BigButtonStyle())
                if numero < 3 {
                    Button("Più chiaro · indizio \(numero + 1) (−5)") { Task { await chiedi() } }
                        .buttonStyle(TextLinkStyle())
                        .disabled(cerco)
                } else {
                    Button("Mostrami la mappa (−15)", action: mappa).buttonStyle(TextLinkStyle())
                }
            } else if restano == 0 {
                Spacer()
                Titolo("Indizi\nfiniti", size: 50, align: .center)
                Paragrafo("Dopo 3 indizi resta la mappa, con il suo malus.", size: 18, align: .center)
                Spacer()
                Button("Mostrami la mappa (−15)", action: mappa).buttonStyle(BigButtonStyle(fontSize: 19, uppercase: false))
            } else if camminata.arrivoLat == nil {
                Spacer()
                Titolo("Non so\ndove andate", size: 44, align: .center)
                Paragrafo("Non ho trovato l'arrivo \"\(camminata.arrivo)\" sulla mappa, quindi niente indizio. Niente penalità.",
                          size: 18, align: .center)
                Spacer()
                Button("Ok", action: fine).buttonStyle(BigButtonStyle())
            } else {
                Titolo("Cosa vedete\nintorno?", size: 44)
                CampoTesto(placeholder: "Una chiesa grande, un tram verde…", testo: $visto)
                Paragrafo("Facoltativo. Restano \(restano) indizi in questo giro.", size: 15)
                Spacer(minLength: 0)
                Button {
                    Task { await chiedi() }
                } label: {
                    if cerco { ProgressView().tint(Palette.crema) } else { Text("Chiedi (−5)") }
                }
                .buttonStyle(BigButtonStyle())
                .disabled(cerco)
            }
        }
    }

    /// Salva il punto indizio (−5) e poi mostra il testo (R6).
    @MainActor
    private func chiedi() async {
        guard numero < 3, usati + numero < 3 else { return }
        cerco = true
        defer { cerco = false }
        let loc = await posizione.leggi(maxSecondi: 8)
        let testo = await Indizi.scrivi(numero: numero + 1, camminata: camminata, adesso: loc)
        let p = Punto(ordine: camminata.punti.count, tipo: .indizio,
                      lat: loc?.coordinate.latitude, lon: loc?.coordinate.longitude, precisione: loc?.horizontalAccuracy)
        p.testo = testo
        p.chi = visto.isEmpty ? nil : visto
        db.insert(p)
        p.camminata = camminata
        try? db.save()
        numero += 1
        withAnimation(.spring(response: 0.4, dampingFraction: 0.7)) { indizio = testo }
    }
}

/// Indizi scritti con regole semplici. Solo parole: niente numeri, frecce o nomi di vie.
enum Indizi {
    @MainActor
    static func scrivi(numero: Int, camminata c: Camminata, adesso: CLLocation?) async -> String {
        guard let la = c.arrivoLat, let lo = c.arrivoLon else { return "Chiedete a qualcuno: io non so dove andate." }
        guard let adesso else { return "Non sento il GPS. Uscite all'aperto e chiedete a chi passa." }
        let arrivo = CLLocation(latitude: la, longitude: lo)
        let d = adesso.distance(from: arrivo)
        let ordinati = c.puntiOrdinati.filter(\.haPosizione)
        let prima = ordinati.last.map { CLLocation(latitude: $0.lat!, longitude: $0.lon!) }

        switch numero {
        case 1:
            let quanto: String
            if d < 250 { quanto = "Ci siete quasi: alzate la testa e guardatevi intorno." }
            else if d < 900 { quanto = "Siete in zona, ma non ancora lì." }
            else if d < 2500 { quanto = "C'è ancora un bel pezzo da fare." }
            else { quanto = "Siete lontani. Molto." }
            guard let prima, prima.distance(from: adesso) > 60 else { return quanto }
            let primaD = prima.distance(from: arrivo)
            let verso = d < primaD - 50 ? "Vi state avvicinando. " : (d > primaD + 50 ? "Vi state allontanando. " : "")
            return verso + quanto
        case 2:
            // davanti o alle spalle, rispetto a come vi siete mossi dall'ultimo punto
            guard let prima, prima.distance(from: adesso) > 40 else {
                return "Fate due passi in una direzione qualsiasi e richiedete: così capisco dove guardate."
            }
            let marcia = rotta(da: prima.coordinate, a: adesso.coordinate)
            let meta = rotta(da: adesso.coordinate, a: arrivo.coordinate)
            var diff = meta - marcia
            while diff > 180 { diff -= 360 }
            while diff < -180 { diff += 360 }
            if abs(diff) < 45 { return "La direzione è giusta. Continuate così." }
            if abs(diff) > 135 { return "Lo state lasciando alle spalle. Tornate indietro." }
            return diff > 0
                ? "È più a destra che davanti: alla prossima, girate a destra."
                : "È più a sinistra che davanti: alla prossima, girate a sinistra."
        default:
            let vicini = await Mappe.postiVicini(arrivo)
            if let posto = vicini.first(where: { $0.lowercased() != c.arrivo.lowercased() }) {
                return "Quando vedete «\(posto)», ci siete quasi."
            }
            return d < 600 ? "È qui intorno. Chiedete a qualcuno: «\(c.arrivo)?»" : "Chiedete a qualcuno di «\(c.arrivo)». Davvero."
        }
    }

    /// Rotta in gradi (0 = nord) da a verso b.
    static func rotta(da a: CLLocationCoordinate2D, a b: CLLocationCoordinate2D) -> Double {
        let f1 = a.latitude * .pi / 180, f2 = b.latitude * .pi / 180
        let dl = (b.longitude - a.longitude) * .pi / 180
        let y = sin(dl) * cos(f2)
        let x = cos(f1) * sin(f2) - sin(f1) * cos(f2) * cos(dl)
        return atan2(y, x) * 180 / .pi
    }
}

// MARK: - Mappa nella nebbia (premium)

/// Scopre solo i quadrati da 50 m intorno ai punti già segnati. Zoom bloccato alto, vista satellite
/// senza nomi di vie, niente GPS dal vivo, niente percorso: non serve a orientarsi.
struct NebbiaSheet: View {
    let camminata: Camminata
    @Environment(\.dismiss) private var dismiss
    @State private var camera: MapCameraPosition = .automatic

    private var visti: [CLLocationCoordinate2D] {
        camminata.puntiOrdinati.compactMap { p in
            guard let la = p.lat, let lo = p.lon else { return nil }
            return CLLocationCoordinate2D(latitude: la, longitude: lo)
        }
    }

    var body: some View {
        ZStack(alignment: .top) {
            if visti.isEmpty {
                Screen(bg: Palette.inchiostro, ink: Palette.crema) {
                    Spacer()
                    Titolo("Tutto\nnebbia", size: 50, align: .center)
                    Paragrafo("Segna qualche punto: ogni punto scopre un quadrato di 50 metri.", size: 18, align: .center)
                    Spacer()
                }
            } else {
                Map(position: $camera, interactionModes: [.pan]) {
                    MapPolygon(Nebbia.poligono(visti))
                        .foregroundStyle(Palette.inchiostro.opacity(0.94))
                }
                .mapStyle(.imagery)
                .ignoresSafeArea()
                .onAppear {
                    if let ultimo = visti.last {
                        camera = .camera(MapCamera(centerCoordinate: ultimo, distance: 500))
                    }
                }
            }
            HStack {
                Occhiello("Mappa nella nebbia")
                    .padding(.horizontal, 14).padding(.vertical, 10)
                    .background(Capsule().fill(Palette.crema))
                Spacer()
                Button("Chiudi") { dismiss() }
                    .buttonStyle(PillStyle(fill: Palette.acido))
            }
            .foregroundStyle(Palette.inchiostro)
            .padding(16)
        }
        .presentationCornerRadius(32)
    }
}

enum Nebbia {
    static let lato: Double = 50

    /// Un grande rettangolo scuro con un buco quadrato per ogni punto.
    static func poligono(_ punti: [CLLocationCoordinate2D]) -> MKPolygon {
        let latC = punti.map(\.latitude).reduce(0, +) / Double(punti.count)
        let lonC = punti.map(\.longitude).reduce(0, +) / Double(punti.count)
        var fuori = [
            CLLocationCoordinate2D(latitude: latC - 0.5, longitude: lonC - 0.5),
            CLLocationCoordinate2D(latitude: latC - 0.5, longitude: lonC + 0.5),
            CLLocationCoordinate2D(latitude: latC + 0.5, longitude: lonC + 0.5),
            CLLocationCoordinate2D(latitude: latC + 0.5, longitude: lonC - 0.5),
        ]
        // quadrati su una griglia fissa da 50 m: punti vicini scoprono lo stesso quadrato, senza sovrapposizioni
        let dLat = lato / 111_320
        let dLon = lato / (111_320 * cos(latC * .pi / 180))
        var celle = Set<[Int]>()
        for p in punti {
            celle.insert([Int(floor(p.latitude / dLat)), Int(floor(p.longitude / dLon))])
        }
        let buchi = celle.map { c -> MKPolygon in
            let la = Double(c[0]) * dLat, lo = Double(c[1]) * dLon
            var q = [
                CLLocationCoordinate2D(latitude: la, longitude: lo),
                CLLocationCoordinate2D(latitude: la, longitude: lo + dLon),
                CLLocationCoordinate2D(latitude: la + dLat, longitude: lo + dLon),
                CLLocationCoordinate2D(latitude: la + dLat, longitude: lo),
            ]
            return MKPolygon(coordinates: &q, count: q.count)
        }
        return MKPolygon(coordinates: &fuori, count: fuori.count, interiorPolygons: buchi)
    }
}
