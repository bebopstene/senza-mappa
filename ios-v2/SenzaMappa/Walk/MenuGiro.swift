import CoreLocation
import SwiftData
import SwiftUI
import UIKit

/// Menu a metà giro: perso, nebbia, squadra, promemoria, schermo, annulla ultimo, regole.
struct MenuGiro: View {
    @Bindable var camminata: Camminata
    var apri: (Pannello) -> Void
    var annullaUltimo: () -> Void
    var aggiornaPromemoria: () -> Void

    @AppStorage(Premium.chiave) private var premium = false
    @Environment(\.dismiss) private var dismiss

    var body: some View {
        ScrollView {
            VStack(spacing: 10) {
                HStack {
                    Occhiello("Menu")
                    Spacer()
                    Button("Chiudi") { dismiss() }.buttonStyle(TextLinkStyle())
                }
                Riga(titolo: "Mi sono perso", nota: "−15", fill: Palette.rosa) { apri(.perso) }
                Riga(titolo: "Mappa nella nebbia", nota: premium ? nil : "Pro", fill: Palette.crema) {
                    apri(premium ? .nebbia : .premium)
                }
                Riga(titolo: "Squadra", nota: "aggiungi qualcuno", fill: Palette.crema) { apri(.squadra) }

                VStack(alignment: .leading, spacing: 10) {
                    Text("Checkpoint").font(Rubik.extrabold.size(20))
                    HStack(spacing: 6) {
                        scelta("A mano", attivo: camminata.modoCheckpoint == "mano") { imposta("mano", minuti: nil) }
                        ForEach([5, 10, 15], id: \.self) { m in
                            scelta("\(m)'", attivo: camminata.modoCheckpoint == "promemoria" && camminata.promemoriaMinuti == m) {
                                imposta("promemoria", minuti: m)
                            }
                        }
                    }
                    Button {
                        if premium { imposta("automatici", minuti: camminata.promemoriaMinuti) } else { apri(.premium) }
                    } label: {
                        HStack {
                            Text(premium ? "Automatici, ogni \(camminata.promemoriaMinuti)'" : "Automatici")
                                .font(Rubik.bold.size(17))
                            Spacer()
                            if camminata.modoCheckpoint == "automatici" {
                                Image(systemName: "checkmark").font(.system(size: 15, weight: .black))
                            } else if !premium {
                                Text("Pro").font(Rubik.black.size(14))
                                    .padding(.horizontal, 10).padding(.vertical, 4)
                                    .background(Capsule().fill(Palette.rosa))
                            }
                        }
                        .padding(.vertical, 12).padding(.horizontal, 16)
                        .background(Capsule().fill(camminata.modoCheckpoint == "automatici" ? Palette.acido : .white))
                    }
                    .buttonStyle(.plain)
                    Paragrafo("Il promemoria è una notifica che vibra. Si cambia quando vuoi.", size: 15)
                }
                .padding(16)
                .background(RoundedRectangle(cornerRadius: 26).fill(Palette.lilla))

                Toggle(isOn: $camminata.schermoAcceso) {
                    VStack(alignment: .leading, spacing: 2) {
                        Text("Schermo sempre acceso").font(Rubik.extrabold.size(18))
                        Text("Comodo, ma la batteria cala in fretta.").font(Rubik.medium.size(15))
                    }
                }
                .tint(Palette.verde)
                .padding(16)
                .background(RoundedRectangle(cornerRadius: 26).fill(Palette.crema))

                Riga(titolo: "Annulla ultimo punto", nota: nil, fill: Palette.crema, action: annullaUltimo)
                Riga(titolo: "Regole", nota: "?", fill: Palette.crema) { apri(.regole) }
            }
            .padding(22)
        }
        .foregroundStyle(Palette.inchiostro)
        .background(Palette.senape.ignoresSafeArea())
        .presentationDetents([.large])
        .presentationCornerRadius(32)
    }

    private func scelta(_ t: String, attivo: Bool, azione: @escaping () -> Void) -> some View {
        Button(t, action: azione)
            .buttonStyle(PillStyle(fill: attivo ? Palette.inchiostro : .white,
                                   ink: attivo ? Palette.crema : Palette.inchiostro, fullWidth: true))
    }

    private func imposta(_ modo: String, minuti: Int?) {
        camminata.modoCheckpoint = modo
        if let minuti { camminata.promemoriaMinuti = minuti }
        UISelectionFeedbackGenerator().selectionChanged()
        aggiornaPromemoria()
    }
}

/// Riga del menu: grande, tutta toccabile.
struct Riga: View {
    let titolo: String
    let nota: String?
    let fill: Color
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            HStack {
                Text(titolo).font(Rubik.extrabold.size(19))
                Spacer()
                if let nota { Text(nota).font(Rubik.bold.size(16)) }
                Image(systemName: "chevron.right").font(.system(size: 14, weight: .heavy))
            }
            .padding(.vertical, 18)
            .padding(.horizontal, 18)
            .background(RoundedRectangle(cornerRadius: 24).fill(fill))
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
    }
}

// MARK: - Passante

/// Passante: chi ha chiesto la strada. Vale 0 punti (deciso il 07/12) ma resta sulla mappa finale.
struct PassanteSheet: View {
    let camminata: Camminata
    var fatto: (Punto) -> Void

    @EnvironmentObject private var posizione: Posizione
    @Environment(\.modelContext) private var db
    @Environment(\.dismiss) private var dismiss
    @State private var salvo = false

    var body: some View {
        Screen(bg: Palette.crema, grain: true) {
            Occhiello("Passante").padding(.top, 14)
            Arcano.passante().frame(width: 130)
            Titolo("Chi ha\nchiesto?", size: 44, align: .center)
            Paragrafo("Il modo più nobile di orientarsi. Vale 0 punti, ma resta sulla mappa finale.", size: 17, align: .center)
            Spacer(minLength: 0)
            ForEach(camminata.persone, id: \.self) { nome in
                Button {
                    Task { await salva(chi: nome) }
                } label: {
                    Text(nome == "Io" ? "Io" : nome)
                }
                .buttonStyle(PillStyle(fill: .white, fullWidth: true))
                .disabled(salvo)
            }
            Button("Lascia stare") { dismiss() }
                .buttonStyle(TextLinkStyle())
        }
        .presentationDetents([.large])
        .presentationCornerRadius(32)
    }

    @MainActor
    private func salva(chi: String) async {
        salvo = true
        let loc = await posizione.leggi(maxSecondi: 6)
        let p = Punto(ordine: camminata.punti.count, tipo: .passante,
                      lat: loc?.coordinate.latitude, lon: loc?.coordinate.longitude, precisione: loc?.horizontalAccuracy)
        p.chi = chi
        db.insert(p)
        p.camminata = camminata
        try? db.save()
        salvo = false
        fatto(p)
    }
}

// MARK: - Squadra

struct SquadraSheet: View {
    @Bindable var camminata: Camminata
    @AppStorage(Premium.chiave) private var premium = false
    @Environment(\.dismiss) private var dismiss
    @State private var nome = ""

    private var puoiAggiungere: Bool { premium || camminata.amici.count < BozzaGiro.amiciGratis }

    var body: some View {
        Screen(bg: Palette.corallo) {
            HStack {
                Occhiello("Squadra")
                Spacer()
                Button("Fatto") { dismiss() }.buttonStyle(TextLinkStyle())
            }
            Titolo("Chi c'è?", size: 54)
            ForEach(Array(camminata.amici.enumerated()), id: \.offset) { i, a in
                HStack {
                    Text(a).font(Rubik.extrabold.size(19))
                    Spacer()
                    Button { camminata.amici.remove(at: i) } label: {
                        Image(systemName: "xmark").font(.system(size: 14, weight: .heavy)).frame(width: 36, height: 36)
                    }
                    .accessibilityLabel("Togli \(a)")
                }
                .padding(.vertical, 8).padding(.leading, 18).padding(.trailing, 8)
                .background(Capsule().fill(Palette.crema))
            }
            if puoiAggiungere {
                HStack(spacing: 8) {
                    CampoTesto(placeholder: "Nome o soprannome", testo: $nome)
                    Button("Aggiungi") {
                        let n = nome.trimmingCharacters(in: .whitespaces)
                        guard !n.isEmpty else { return }
                        camminata.amici.append(n)
                        nome = ""
                    }
                    .buttonStyle(PillStyle(fill: Palette.inchiostro, ink: Palette.crema))
                }
            } else {
                Paragrafo("Dalla 4ª persona serve il premium.", size: 17, weight: .bold)
            }
            Spacer()
        }
        .presentationDetents([.large])
        .presentationCornerRadius(32)
    }
}

// MARK: - Regole

struct RegoleSheet: View {
    @Environment(\.dismiss) private var dismiss

    private let righe: [(String, String)] = [
        ("Checkpoint", "+\(Punteggio.checkpoint) se è ad almeno 200 m dall'ultimo punto"),
        ("Sosta", "+\(Punteggio.sosta) per ogni posto dove vi fermate"),
        ("Km a piedi", "+\(Punteggio.perKm) per km, calcolati alla fine"),
        ("Passante", "0 punti, ma è il modo più nobile"),
        ("Indizio", "\(Punteggio.indizio), al massimo 3 a giro (premium)"),
        ("Mappa 30 s", "\(Punteggio.perso)"),
        ("Sono in difficoltà", "Mappa gratis, finché serve"),
    ]

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 12) {
                HStack {
                    Occhiello("Regole")
                    Spacer()
                    Button("Chiudi") { dismiss() }.buttonStyle(TextLinkStyle())
                }
                Titolo("Come si\nfanno punti", size: 44)
                ForEach(righe, id: \.0) { voce, testo in
                    VStack(alignment: .leading, spacing: 2) {
                        Text(voce).font(Rubik.extrabold.size(19))
                        Text(testo).font(Rubik.medium.size(16))
                    }
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .padding(16)
                    .background(RoundedRectangle(cornerRadius: 22).fill(Palette.crema))
                }
                Paragrafo("Niente mappa durante il giro. Il timer non si ferma mai. Alla chiusura si scopre tutto.", size: 16)
            }
            .padding(22)
        }
        .foregroundStyle(Palette.inchiostro)
        .background(Palette.lilla.ignoresSafeArea())
        .presentationCornerRadius(32)
    }
}
