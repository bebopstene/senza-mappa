import Foundation
import SwiftUI

/// Numeri di tutti i giri chiusi: servono a sbloccare i tarocchi della collezione.
/// Si ricalcolano ogni volta (come il punteggio), niente da salvare.
struct Statistiche {
    var giri = 0
    var giriDaSolo = 0
    var checkpoint = 0
    var metri: Double = 0
    var soste = 0
    var postiDiversi = 0
    var passanti = 0
    var mappe = 0
    var foto = 0
    var forni = 0
    var giriAllaCieca = 0
    var giriNotturni = 0
    var giriInBanda = 0
    var giroPiuLungo: Double = 0
    var giroPiuLento: TimeInterval = 0
    var maxMappeInUnGiro = 0

    init(_ camminate: [Camminata]) {
        var posti = Set<String>()
        let cal = Calendar.current
        for c in camminate where !c.aperta {
            let r = Punteggio.calcola(c)
            giri += 1
            if c.amici.isEmpty { giriDaSolo += 1 }
            if c.amici.count >= 3 { giriInBanda += 1 }
            checkpoint += r.checkpointValidi
            metri += r.metri
            soste += r.soste
            passanti += r.passanti
            mappe += r.mappe
            maxMappeInUnGiro = max(maxMappeInUnGiro, r.mappe)
            giroPiuLungo = max(giroPiuLungo, r.metri)
            giroPiuLento = max(giroPiuLento, r.durata)
            if r.mappe == 0, r.indizi == 0, r.checkpointValidi >= 3 { giriAllaCieca += 1 }
            let ora = cal.component(.hour, from: c.iniziata)
            if ora >= 22 || ora < 5 { giriNotturni += 1 }
            for p in c.punti where p.tipoPunto == .sosta {
                if p.foto != nil { foto += 1 }
                if p.categoria == CategoriaSosta.forno.rawValue { forni += 1 }
                posti.insert(p.postoId?.uuidString ?? (p.nomePosto ?? "").lowercased())
            }
        }
        posti.remove("")
        postiDiversi = posti.count
    }
}

/// Un tarocco della collezione: 22 arcani maggiori, ognuno con il suo traguardo.
struct Tarocco: Identifiable {
    let numero: String
    let nome: String
    let come: String
    let sfondo: Color
    let ink: Color
    let figura: Arcano
    /// valore raggiunto e obiettivo
    let misura: (Statistiche) -> (Double, Double)

    var id: String { numero }

    func progresso(_ s: Statistiche) -> Double {
        let (fatto, serve) = misura(s)
        return min(1, fatto / max(serve, 1))
    }
    func sbloccato(_ s: Statistiche) -> Bool { progresso(s) >= 1 }

    /// "3 / 10", in km dove serve.
    func conteggio(_ s: Statistiche) -> String {
        let (fatto, serve) = misura(s)
        return "\(Int(min(fatto, serve).rounded(.down))) / \(Int(serve))"
    }
}

enum Collezione {
    private static func n(_ v: Int) -> Double { Double(v) }
    private static func km(_ m: Double) -> Double { m / 1000 }

    /// Lista di lavoro: nomi e soglie si decidono su Notion ("Tarocchi collezionabili").
    static let mazzo: [Tarocco] = [
        .init(numero: "0", nome: "Il Viandante", come: "Chiudi il primo giro.",
              sfondo: Palette.senape, ink: Palette.inchiostro, figura: .viandante(),
              misura: { (n($0.giri), 1) }),
        .init(numero: "I", nome: "L'Oste", come: "Fai la prima sosta.",
              sfondo: Palette.acido, ink: Palette.inchiostro, figura: .oste(),
              misura: { (n($0.soste), 1) }),
        .init(numero: "II", nome: "Il Passante", come: "Chiedi la strada a 10 passanti.",
              sfondo: Palette.lilla, ink: Palette.inchiostro, figura: .passante(),
              misura: { (n($0.passanti), 10) }),
        .init(numero: "III", nome: "La Corridora", come: "Cammina 10 km in tutto.",
              sfondo: Palette.corallo, ink: Palette.inchiostro, figura: .corridora(),
              misura: { (km($0.metri), 10) }),
        .init(numero: "IV", nome: "La Bendata", come: "Chiudi un giro senza mappa né indizi (almeno 3 checkpoint).",
              sfondo: Palette.rosa, ink: Palette.inchiostro, figura: .viandante(occhi: .benda, bocca: .sorriso, corpo: Palette.senape),
              misura: { (n($0.giriAllaCieca), 1) }),
        .init(numero: "V", nome: "Lo Sbirciatore", come: "Apri la mappa da 30 secondi. Capita.",
              sfondo: Palette.blu, ink: Palette.crema, figura: .passante(corpo: Palette.acido, occhi: .grandi),
              misura: { (n($0.mappe), 1) }),
        .init(numero: "VI", nome: "Il Fornaio", come: "Fermati in 5 forni.",
              sfondo: Palette.verde, ink: Palette.crema, figura: .oste(corpo: Palette.crema, occhi: .grandi, bocca: .piatta),
              misura: { (n($0.forni), 5) }),
        .init(numero: "VII", nome: "La Notturna", come: "Parti tra le 22 e le 5.",
              sfondo: Palette.inchiostro, ink: Palette.crema, figura: .corridora(corpo: Palette.blu, occhi: .mezzaluna),
              misura: { (n($0.giriNotturni), 1) }),
        .init(numero: "VIII", nome: "La Banda", come: "Fai un giro con almeno 3 amici.",
              sfondo: Palette.acido, ink: Palette.inchiostro, figura: .oste(corpo: Palette.lilla, occhi: .tondi, bocca: .sorriso),
              misura: { (n($0.giriInBanda), 1) }),
        .init(numero: "IX", nome: "L'Eremita", come: "Chiudi 10 giri da solo.",
              sfondo: Palette.lilla, ink: Palette.inchiostro, figura: .viandante(occhi: .tondi, bocca: .piatta, corpo: Palette.verde),
              misura: { (n($0.giriDaSolo), 10) }),
        .init(numero: "X", nome: "La Ruota", come: "Chiudi 10 giri.",
              sfondo: Palette.senape, ink: Palette.inchiostro, figura: .corridora(corpo: Palette.corallo, occhi: .grandi),
              misura: { (n($0.giri), 10) }),
        .init(numero: "XI", nome: "La Forza", come: "Un giro da 10 km.",
              sfondo: Palette.corallo, ink: Palette.inchiostro, figura: .passante(corpo: Palette.rosa, occhi: .mezzaluna),
              misura: { (km($0.giroPiuLungo), 10) }),
        .init(numero: "XII", nome: "L'Appeso", come: "Perditi 3 volte nello stesso giro.",
              sfondo: Palette.rosa, ink: Palette.inchiostro, figura: .viandante(occhi: .grandi, bocca: .piatta, corpo: Palette.lilla),
              misura: { (n($0.maxMappeInUnGiro), 3) }),
        .init(numero: "XIII", nome: "Il Cartografo", come: "100 checkpoint validi in tutto.",
              sfondo: Palette.blu, ink: Palette.crema, figura: .passante(corpo: Palette.crema, occhi: .tondi),
              misura: { (n($0.checkpoint), 100) }),
        .init(numero: "XIV", nome: "La Temperanza", come: "Fermati in 25 posti diversi.",
              sfondo: Palette.verde, ink: Palette.crema, figura: .oste(corpo: Palette.acido, occhi: .mezzaluna, bocca: .sorriso),
              misura: { (n($0.postiDiversi), 25) }),
        .init(numero: "XV", nome: "Il Bar Sport", come: "50 soste in tutto.",
              sfondo: Palette.inchiostro, ink: Palette.crema, figura: .oste(corpo: Palette.corallo, occhi: .grandi, bocca: .ghigno),
              misura: { (n($0.soste), 50) }),
        .init(numero: "XVI", nome: "La Torre", come: "Cammina 100 km in tutto.",
              sfondo: Palette.corallo, ink: Palette.inchiostro, figura: .corridora(corpo: Palette.senape, occhi: .mezzaluna),
              misura: { (km($0.metri), 100) }),
        .init(numero: "XVII", nome: "La Stella", come: "Colleziona 50 foto delle soste.",
              sfondo: Palette.lilla, ink: Palette.inchiostro, figura: .passante(corpo: Palette.senape, occhi: .grandi),
              misura: { (n($0.foto), 50) }),
        .init(numero: "XVIII", nome: "La Luna", come: "1000 checkpoint validi in tutto.",
              sfondo: Palette.blu, ink: Palette.crema, figura: .viandante(occhi: .mezzaluna, bocca: .sorriso, corpo: Palette.lilla),
              misura: { (n($0.checkpoint), 1000) }),
        .init(numero: "XIX", nome: "Il Sole", come: "Un giro di almeno 4 ore.",
              sfondo: Palette.senape, ink: Palette.inchiostro, figura: .oste(corpo: Palette.senape, occhi: .tondi, bocca: .sorriso),
              misura: { ($0.giroPiuLento / 3600, 4) }),
        .init(numero: "XX", nome: "Il Giudizio", come: "Cammina 500 km in tutto.",
              sfondo: Palette.rosa, ink: Palette.inchiostro, figura: .corridora(corpo: Palette.verde, occhi: .grandi),
              misura: { (km($0.metri), 500) }),
        .init(numero: "XXI", nome: "Il Mondo", come: "Cammina 1000 km in tutto.",
              sfondo: Palette.acido, ink: Palette.inchiostro, figura: .viandante(occhi: .grandi, bocca: .ghigno, corpo: Palette.blu),
              misura: { (km($0.metri), 1000) }),
    ]
}
