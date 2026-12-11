import Foundation
import SwiftData

/// Una camminata. Il punteggio non si salva: si ricalcolerà dai punti.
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
    /// "mano", "promemoria" o "automatici"
    var modoCheckpoint: String
    var promemoriaMinuti: Int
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
}

/// Un punto segnato. Lat/lon restano nascosti fino alla chiusura (modalità alla cieca).
@Model
final class Punto {
    var id: UUID
    var ordine: Int
    /// "partenza", "checkpoint", "sosta", "passante"
    var tipo: String
    var quando: Date
    var lat: Double?
    var lon: Double?
    var precisione: Double?
    var camminata: Camminata?

    init(ordine: Int, tipo: String, lat: Double?, lon: Double?, precisione: Double?) {
        self.id = UUID()
        self.ordine = ordine
        self.tipo = tipo
        self.quando = .now
        self.lat = lat
        self.lon = lon
        self.precisione = precisione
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
