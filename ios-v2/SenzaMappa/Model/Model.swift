import Foundation
import SwiftData

/// Una camminata. Il punteggio non si salva: si ricalcola dai punti (Punteggio.swift).
@Model
final class Camminata {
    var id: UUID
    var nome: String
    var iniziata: Date
    var chiusa: Date?
    /// Amici del giro, oltre a chi usa l'app.
    var amici: [String]
    var partenza: String
    var tappe: [String]
    var arrivo: String
    /// Coordinate dell'arrivo scelto, cercate all'avvio. Servono per "Siete arrivati?" e per il percorso ottimale.
    var arrivoLat: Double?
    var arrivoLon: Double?
    /// "mano", "promemoria" o "automatici"
    var modoCheckpoint: String
    var promemoriaMinuti: Int
    var schermoAcceso: Bool = false
    /// Percorso a piedi ricalcolato alla chiusura (metri) e percorso ottimale partenza → arrivo.
    var percorsoMetri: Double?
    var ottimaleMetri: Double?
    /// Polilinee codificate come [lat, lon, lat, lon, …]
    var percorsoCoordinate: [Double] = []
    var ottimaleCoordinate: [Double] = []
    /// Momento migliore votato nella premiazione (id del punto), solo premium.
    var momentoMigliore: UUID?
    @Relationship(deleteRule: .cascade, inverse: \Punto.camminata)
    var punti: [Punto]

    init(nome: String, amici: [String], partenza: String, tappe: [String], arrivo: String,
         modoCheckpoint: String, promemoriaMinuti: Int) {
        self.id = UUID()
        self.nome = nome
        self.iniziata = .now
        self.chiusa = nil
        self.amici = amici
        self.partenza = partenza
        self.tappe = tappe
        self.arrivo = arrivo
        self.modoCheckpoint = modoCheckpoint
        self.promemoriaMinuti = promemoriaMinuti
        self.punti = []
    }

    var aperta: Bool { chiusa == nil }

    /// Punti in ordine di tempo (la relazione SwiftData non garantisce l'ordine).
    var puntiOrdinati: [Punto] {
        punti.sorted { ($0.quando, $0.ordine) < ($1.quando, $1.ordine) }
    }

    /// Persone del giro: chi usa l'app più gli amici.
    var persone: [String] { ["Io"] + amici }
}

enum TipoPunto: String, CaseIterable {
    case partenza, checkpoint, checkpointAuto, sosta, passante, perso, indizio, difficolta, arrivo
}

/// Un punto segnato. Lat/lon restano nascosti fino alla chiusura (modalità alla cieca, R4).
@Model
final class Punto {
    var id: UUID
    var ordine: Int
    /// TipoPunto.rawValue
    var tipo: String
    var quando: Date
    var lat: Double?
    var lon: Double?
    var precisione: Double?
    /// true se il GPS non ha risposto: l'ora è salvata, la posizione si ritenta al rientro nell'app.
    var inSospeso: Bool = false
    // Sosta
    var categoria: String?
    var nomePosto: String?
    var voto: Int?
    @Attribute(.externalStorage) var foto: Data?
    var postoId: UUID?
    /// Passante: chi ha chiesto. Indizio: il testo ricevuto.
    var chi: String?
    var testo: String?
    var camminata: Camminata?

    init(ordine: Int, tipo: TipoPunto, lat: Double?, lon: Double?, precisione: Double?) {
        self.id = UUID()
        self.ordine = ordine
        self.tipo = tipo.rawValue
        self.quando = .now
        self.lat = lat
        self.lon = lon
        self.precisione = precisione
    }

    var tipoPunto: TipoPunto { TipoPunto(rawValue: tipo) ?? .checkpoint }
    var haPosizione: Bool { lat != nil && lon != nil }
}

/// Un posto dove ci si è fermati (ex bangla): riconosciuto entro 40 m nelle soste successive.
@Model
final class Posto {
    var id: UUID
    var nome: String
    var categoria: String
    var lat: Double
    var lon: Double
    var primaVolta: Date
    var visite: Int
    /// Salvato nella lista "da provare" dalla sezione I posti.
    var daProvare: Bool = false

    init(nome: String, categoria: String, lat: Double, lon: Double) {
        self.id = UUID()
        self.nome = nome
        self.categoria = categoria
        self.lat = lat
        self.lon = lon
        self.primaVolta = .now
        self.visite = 1
    }
}

/// Bozza del nuovo giro mentre si attraversano i 4 passi dell'Avvio.
struct BozzaGiro {
    var conAmici = false
    var amici: [String] = []
    var partenzaDaQui = true
    var partenza = ""
    var tappe: [String] = []
    var arrivo = ""
    var modoCheckpoint = "mano"
    var promemoriaMinuti = 10

    static let amiciGratis = 3
}

/// Categorie fisse della sosta, più "Altro".
enum CategoriaSosta: String, CaseIterable, Identifiable {
    case market = "Market"
    case bar = "Bar"
    case pub = "Pub"
    case gelato = "Gelato"
    case forno = "Forno"
    case parco = "Parco"
    case altro = "Altro"
    var id: String { rawValue }

    /// Legge anche i nomi vecchi già salvati ("Minimarket" → Market).
    init?(salvata: String) {
        if salvata == "Minimarket" { self = .market } else { self.init(rawValue: salvata) }
    }
}
