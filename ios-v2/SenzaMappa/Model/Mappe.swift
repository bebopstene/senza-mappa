import CoreLocation
import Foundation
import MapKit
import SwiftData

/// Tutto quello che usa Apple Maps: cercare l'arrivo, i nomi dei posti vicini, il percorso a piedi.
/// Al posto di Overpass e di /api/route della v1: nativo e senza chiavi.
enum Mappe {
    /// Cerca le coordinate di un posto scritto a mano ("Bar Sole", "Arco della Pace"),
    /// vicino a `vicino` se c'è.
    static func cerca(_ testo: String, vicino: CLLocation?) async -> CLLocationCoordinate2D? {
        let t = testo.trimmingCharacters(in: .whitespaces)
        guard !t.isEmpty else { return nil }
        let req = MKLocalSearch.Request()
        req.naturalLanguageQuery = t
        if let vicino {
            req.region = MKCoordinateRegion(center: vicino.coordinate, latitudinalMeters: 20_000, longitudinalMeters: 20_000)
        }
        let risposta = try? await MKLocalSearch(request: req).start()
        return risposta?.mapItems.first?.placemark.coordinate
    }

    /// Nomi dei posti entro 60 m, il più vicino per primo (per "Trovato qui vicino").
    static func postiVicini(_ loc: CLLocation) async -> [String] {
        let req = MKLocalPointsOfInterestRequest(center: loc.coordinate, radius: 60)
        req.pointOfInterestFilter = MKPointOfInterestFilter(including: [
            .bakery, .brewery, .cafe, .foodMarket, .nightlife, .restaurant, .park, .store, .winery,
        ])
        guard let risposta = try? await MKLocalSearch(request: req).start() else { return [] }
        return risposta.mapItems
            .compactMap { item -> (String, Double)? in
                guard let nome = item.name else { return nil }
                let d = loc.distance(from: CLLocation(latitude: item.placemark.coordinate.latitude,
                                                      longitude: item.placemark.coordinate.longitude))
                return (nome, d)
            }
            .sorted { $0.1 < $1.1 }
            .map(\.0)
    }

    /// Percorso a piedi tra punti consecutivi. Se un tratto fallisce si disegna dritto, come nella v1.
    static func percorsoAPiedi(_ punti: [CLLocationCoordinate2D]) async -> [CLLocationCoordinate2D] {
        guard punti.count >= 2 else { return punti }
        var linea: [CLLocationCoordinate2D] = [punti[0]]
        for i in 1..<punti.count {
            let pezzo = await tratto(da: punti[i - 1], a: punti[i])
            linea.append(contentsOf: pezzo.dropFirst())
        }
        return linea
    }

    /// Un tratto a piedi con MKDirections. Con `piuCorto` chiede anche le alternative e tiene la più corta.
    /// Se Apple Maps non risponde (due tentativi), il tratto resta dritto.
    private static func tratto(da a: CLLocationCoordinate2D, a b: CLLocationCoordinate2D,
                               piuCorto: Bool = false) async -> [CLLocationCoordinate2D] {
        // tratti cortissimi: inutile chiedere il percorso
        if CLLocation(latitude: a.latitude, longitude: a.longitude)
            .distance(from: CLLocation(latitude: b.latitude, longitude: b.longitude)) < 40 {
            return [a, b]
        }
        let req = MKDirections.Request()
        req.source = MKMapItem(placemark: MKPlacemark(coordinate: a))
        req.destination = MKMapItem(placemark: MKPlacemark(coordinate: b))
        req.transportType = .walking
        req.requestsAlternateRoutes = piuCorto
        var trovate: [MKRoute] = []
        for tentativo in 0..<2 where trovate.isEmpty {
            if tentativo > 0 { try? await Task.sleep(for: .seconds(1)) }
            trovate = (try? await MKDirections(request: req).calculate().routes) ?? []
        }
        guard let route = trovate.min(by: { $0.distance < $1.distance }) else { return [a, b] }
        let poly = route.polyline
        var coords = [CLLocationCoordinate2D](repeating: kCLLocationCoordinate2DInvalid, count: poly.pointCount)
        poly.getCoordinates(&coords, range: NSRange(location: 0, length: poly.pointCount))
        return coords.isEmpty ? [a, b] : coords
    }

    static func piatta(_ c: [CLLocationCoordinate2D]) -> [Double] {
        c.flatMap { [$0.latitude, $0.longitude] }
    }

    static func coordinate(_ piatta: [Double]) -> [CLLocationCoordinate2D] {
        stride(from: 0, to: piatta.count - 1, by: 2).map {
            CLLocationCoordinate2D(latitude: piatta[$0], longitude: piatta[$0 + 1])
        }
    }

    /// Calcola e salva percorso fatto e percorso ottimale (partenza → arrivo scelto).
    @MainActor
    static func calcolaPercorsi(_ c: Camminata, db: ModelContext) async {
        let tappe = c.puntiOrdinati.compactMap { p -> CLLocationCoordinate2D? in
            guard let la = p.lat, let lo = p.lon else { return nil }
            return CLLocationCoordinate2D(latitude: la, longitude: lo)
        }
        guard tappe.count >= 2 else { return }
        let fatto = await percorsoAPiedi(tappe)
        c.percorsoCoordinate = piatta(fatto)
        c.percorsoMetri = Geo.lunghezza(c.percorsoCoordinate)
        // Percorso ottimale: la strada a piedi più corta da A (partenza) a B (dove avete chiuso),
        // come la calcola Apple Maps. Niente tappe in mezzo.
        if let a = tappe.first, let b = tappe.last {
            let ottimale = await tratto(da: a, a: b, piuCorto: true)
            c.ottimaleCoordinate = piatta(ottimale)
            c.ottimaleMetri = Geo.lunghezza(c.ottimaleCoordinate)
        }
        try? db.save()
    }
}

/// Riconosce un posto già visto entro 40 m, o ne crea uno nuovo.
enum Posti {
    @MainActor
    static func trovaOCrea(nome: String, categoria: String, lat: Double, lon: Double, db: ModelContext) -> Posto {
        let tutti = (try? db.fetch(FetchDescriptor<Posto>())) ?? []
        let vicino = tutti
            .map { ($0, Geo.distanza(($0.lat, $0.lon), (lat, lon))) }
            .filter { $0.1 <= Geo.raggioStessoPosto }
            .min { $0.1 < $1.1 }?.0
        if let vicino {
            vicino.visite += 1
            if vicino.nome.isEmpty || vicino.nome.hasPrefix("Sosta") { vicino.nome = nome }
            return vicino
        }
        let nuovo = Posto(nome: nome, categoria: categoria, lat: lat, lon: lon)
        db.insert(nuovo)
        return nuovo
    }

    /// Un posto già visto entro 40 m, se c'è (per proporre il nome nella sosta).
    @MainActor
    static func giaVisto(lat: Double, lon: Double, db: ModelContext) -> Posto? {
        let tutti = (try? db.fetch(FetchDescriptor<Posto>())) ?? []
        return tutti
            .map { ($0, Geo.distanza(($0.lat, $0.lon), (lat, lon))) }
            .filter { $0.1 <= Geo.raggioStessoPosto }
            .min { $0.1 < $1.1 }?.0
    }
}
