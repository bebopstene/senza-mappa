import CoreLocation
import Foundation

/// Regole di distanza, come nella v1 (src/lib/geo.ts).
enum Geo {
    /// Sotto questa precisione (metri) il GPS è "incerto".
    static let precisioneMassima: Double = 50
    /// Un checkpoint vale punti solo se dista almeno 200 m dal punto precedente.
    static let distanzaMinimaPunti: Double = 200
    /// Una sosta entro 40 m da un posto già visto è lo stesso posto.
    static let raggioStessoPosto: Double = 40

    static func distanza(_ a: (Double, Double), _ b: (Double, Double)) -> Double {
        CLLocation(latitude: a.0, longitude: a.1).distance(from: CLLocation(latitude: b.0, longitude: b.1))
    }

    static func distanza(_ a: Punto, _ b: Punto) -> Double? {
        guard let la = a.lat, let oa = a.lon, let lb = b.lat, let ob = b.lon else { return nil }
        return distanza((la, oa), (lb, ob))
    }

    /// Lunghezza di una polilinea [lat, lon, lat, lon, …]
    static func lunghezza(_ c: [Double]) -> Double {
        guard c.count >= 4 else { return 0 }
        var tot: Double = 0
        var i = 2
        while i + 1 < c.count {
            tot += distanza((c[i - 2], c[i - 1]), (c[i], c[i + 1]))
            i += 2
        }
        return tot
    }
}

/// Punteggio v2. Non si salva mai: si ricalcola dai punti della camminata.
/// Differenze dalla v1: il passante vale 0 (deciso il 07/12), le soste sostituiscono i bangla
/// e niente conta il consumo (linea guida Apple 1.4.3), l'indizio costa 5.
enum Punteggio {
    static let checkpoint = 2
    static let sosta = 5
    static let perKm = 3
    static let perso = -15
    static let indizio = -5
    static let passante = 0

    struct Riga: Identifiable {
        let voce: String
        let quantita: String
        let punti: Int
        var id: String { voce }
    }

    struct Risultato {
        let totale: Int
        let righe: [Riga]
        let metri: Double
        let durata: TimeInterval
        let checkpoint: Int
        let checkpointValidi: Int
        let soste: Int
        let mappe: Int
        let indizi: Int
        let passanti: Int
    }

    /// Esito di un checkpoint appena segnato, per il timbro.
    enum Esito: Equatable {
        case punti(Int)
        case troppoVicino
        case inSospeso
    }

    /// Checkpoint che valgono punti: almeno 200 m dal punto con posizione che lo precede.
    static func checkpointValidi(_ punti: [Punto]) -> [Punto] {
        var validi: [Punto] = []
        var precedente: Punto?
        for p in punti {
            guard p.haPosizione else { continue }
            if p.tipoPunto == .checkpoint || p.tipoPunto == .checkpointAuto,
               let prec = precedente, let d = Geo.distanza(prec, p), d >= Geo.distanzaMinimaPunti {
                validi.append(p)
            }
            precedente = p
        }
        return validi
    }

    /// Esito dell'ultimo punto aggiunto (che deve essere l'ultimo di `punti`).
    static func esito(ultimo p: Punto, in punti: [Punto]) -> Esito {
        if p.inSospeso || !p.haPosizione { return .inSospeso }
        let prima = punti.filter { $0.id != p.id && $0.haPosizione && $0.quando <= p.quando }
        guard let prec = prima.last, let d = Geo.distanza(prec, p) else { return .punti(checkpoint) }
        return d >= Geo.distanzaMinimaPunti ? .punti(checkpoint) : .troppoVicino
    }

    /// Metri camminati: percorso ricalcolato se c'è, altrimenti linee dritte tra i punti.
    static func metri(_ c: Camminata) -> Double {
        if let m = c.percorsoMetri { return m }
        let coord = c.puntiOrdinati.compactMap { p -> [Double]? in
            guard let la = p.lat, let lo = p.lon else { return nil }
            return [la, lo]
        }.flatMap { $0 }
        return Geo.lunghezza(coord)
    }

    static func calcola(_ c: Camminata) -> Risultato {
        let punti = c.puntiOrdinati
        let validi = checkpointValidi(punti).count
        let tuttiCheckpoint = punti.filter { $0.tipoPunto == .checkpoint || $0.tipoPunto == .checkpointAuto }.count
        let soste = punti.filter { $0.tipoPunto == .sosta }.count
        let persi = punti.filter { $0.tipoPunto == .perso }.count
        let indizi = punti.filter { $0.tipoPunto == .indizio }.count
        let passanti = punti.filter { $0.tipoPunto == .passante }.count
        let metriFatti = Self.metri(c)
        let km = metriFatti / 1000

        let righe = [
            Riga(voce: "Checkpoint validi", quantita: "\(validi)", punti: validi * checkpoint),
            Riga(voce: "Soste", quantita: "\(soste)", punti: soste * sosta),
            Riga(voce: "Km a piedi", quantita: Self.km(metriFatti), punti: Int((km * Double(perKm)).rounded())),
            Riga(voce: "Passanti", quantita: "\(passanti)", punti: passanti * passante),
            Riga(voce: "Indizi", quantita: "\(indizi)", punti: indizi * indizio),
            Riga(voce: "Mappe aperte", quantita: "\(persi)", punti: persi * perso),
        ]
        let fine = c.chiusa ?? punti.last?.quando ?? c.iniziata
        return Risultato(
            totale: righe.reduce(0) { $0 + $1.punti },
            righe: righe,
            metri: metriFatti,
            durata: max(0, fine.timeIntervalSince(c.iniziata)),
            checkpoint: tuttiCheckpoint,
            checkpointValidi: validi,
            soste: soste,
            mappe: persi,
            indizi: indizi,
            passanti: passanti
        )
    }

    static func km(_ metri: Double) -> String {
        String(format: "%.1f km", metri / 1000).replacingOccurrences(of: ".", with: ",")
    }

    static func durata(_ t: TimeInterval) -> String {
        let m = Int(t / 60)
        return m >= 60 ? "\(m / 60) h \(m % 60)'" : "\(m)'"
    }
}
