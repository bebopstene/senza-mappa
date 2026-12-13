import CoreLocation
import SwiftData
import SwiftUI
import UIKit

/// Flusso 2 · Camminata alla cieca.
/// Niente mappa, coordinate o direzioni a schermo (R4). La posizione si legge solo al tap (niente tracciamento).
/// Ogni punto va su disco prima del timbro (R6). Dopo ogni punto c'è Annulla per 5 secondi. Il timer non si ferma mai.
struct CamminataView: View {
    let id: UUID
    var esci: () -> Void
    var rivela: (UUID) -> Void

    @Query private var trovate: [Camminata]

    init(id: UUID, esci: @escaping () -> Void, rivela: @escaping (UUID) -> Void) {
        self.id = id
        self.esci = esci
        self.rivela = rivela
        _trovate = Query(filter: #Predicate<Camminata> { $0.id == id })
    }

    var body: some View {
        if let c = trovate.first {
            GiroInCorso(camminata: c, esci: esci, rivela: rivela)
        } else {
            Screen(bg: Palette.crema) {
                Spacer()
                Titolo("Giro\nsparito", size: 44, align: .center)
                Spacer()
                Button("Torna a casa", action: esci).buttonStyle(BigButtonStyle())
            }
        }
    }
}

/// Pannelli che si aprono sopra la camminata.
enum Pannello: String, Identifiable {
    case menu, sosta, passante, perso, nebbia, squadra, regole, premium
    var id: String { rawValue }
}

struct GiroInCorso: View {
    @Bindable var camminata: Camminata
    var esci: () -> Void
    var rivela: (UUID) -> Void

    @EnvironmentObject private var posizione: Posizione
    @EnvironmentObject private var notifiche: Notifiche
    @Environment(\.modelContext) private var db
    @Environment(\.scenePhase) private var scenePhase

    @State private var pannello: Pannello?
    @State private var checkpoint: StatoCheckpoint?
    @State private var avviso: Avviso?
    @State private var chiusura = false
    @State private var prossimo: Date?

    private var risultato: Punteggio.Risultato { Punteggio.calcola(camminata) }
    private var segnati: Int { camminata.punti.filter { $0.tipoPunto != .partenza }.count }

    var body: some View {
        ZStack {
            Screen(bg: Palette.acido, spacing: 12) {
                intestazione
                Spacer(minLength: 0)
                centro
                Spacer(minLength: 0)
                stato
                Button {
                    avviaCheckpoint(auto: false)
                } label: {
                    Text("Checkpoint")
                }
                .buttonStyle(BigButtonStyle(height: 96, fontSize: 34))
                .accessibilityHint("Legge la posizione e segna un punto")

                Button("Sosta") { pannello = .sosta }
                    .buttonStyle(BigButtonStyle(fill: Palette.corallo, ink: Palette.inchiostro, height: 68, fontSize: 24))

                // Passante e Chiudi in basso, lontani da Sosta.
                HStack(spacing: 10) {
                    Button("Passante") { pannello = .passante }
                        .buttonStyle(PillStyle(fill: Palette.crema, fullWidth: true))
                    Button("Chiudi") { withAnimation { chiusura = true } }
                        .buttonStyle(PillStyle(fill: .clear, fullWidth: true))
                        .overlay(Capsule().strokeBorder(Palette.inchiostro, lineWidth: 3))
                }
                .padding(.top, 18)
            }

            if let checkpoint {
                PannelloCheckpoint(
                    stato: checkpoint,
                    annulla: { posizione.annulla(); withAnimation { self.checkpoint = nil } },
                    riprova: { riprovaCheckpoint() },
                    salvaDopo: { salvaInSospeso() }
                )
                .transition(.opacity)
                .zIndex(2)
            }

            if let avviso {
                VStack {
                    Spacer()
                    Timbro(titolo: avviso.titolo, sotto: avviso.sotto, fill: avviso.fill)
                        .padding(.horizontal, 30)
                        .transition(.scale(scale: 2.2).combined(with: .opacity))
                        .allowsHitTesting(false)
                    Spacer()
                    BarraAnnulla(testo: avviso.barra, azione: avviso.azione, secondi: avviso.secondi,
                                 iniziata: avviso.iniziato) { annullaUltimo(avviso) }
                        .padding(.horizontal, 16)
                        .padding(.bottom, 12)
                        .transition(.move(edge: .bottom).combined(with: .opacity))
                }
                .zIndex(3)
                .task(id: avviso.id) {
                    try? await Task.sleep(for: .seconds(Double(avviso.secondi)))
                    if self.avviso?.id == avviso.id {
                        withAnimation(.easeOut) { self.avviso = nil }
                    }
                }
            }

            if chiusura {
                ChiusuraFlow(camminata: camminata, annulla: {
                    withAnimation { chiusura = false }
                }, chiusa: {
                    chiusura = false
                    rivela(camminata.id)
                })
                .transition(.opacity)
                .zIndex(4)
            }
        }
        .sheet(item: $pannello) { p in
            pannelloView(p)
        }
        .onAppear {
            UIApplication.shared.isIdleTimerDisabled = camminata.schermoAcceso
            consumaAutomatico()
            Task { prossimo = await Promemoria.prossimo() }
        }
        .onDisappear { UIApplication.shared.isIdleTimerDisabled = false }
        .onChange(of: notifiche.segnaAutomatico) { _, _ in consumaAutomatico() }
        .onChange(of: scenePhase) { _, fase in
            guard fase == .active else { return }
            Task {
                await ritentaSospesi()
                prossimo = await Promemoria.prossimo()
            }
        }
        .onChange(of: camminata.schermoAcceso) { _, acceso in
            UIApplication.shared.isIdleTimerDisabled = acceso
        }
    }

    @ViewBuilder
    private func pannelloView(_ p: Pannello) -> some View {
        switch p {
        case .menu:
            MenuGiro(camminata: camminata, apri: { prossimo in
                pannello = nil
                Task {
                    try? await Task.sleep(for: .milliseconds(450))
                    pannello = prossimo
                }
            }, annullaUltimo: {
                pannello = nil
                annullaUltimoPunto()
            }, aggiornaPromemoria: {
                Task {
                    await Promemoria.programma(per: camminata)
                    prossimo = await Promemoria.prossimo()
                }
            })
        case .sosta:
            SostaSheet(camminata: camminata) { punto in
                pannello = nil
                mostra(Avviso(titolo: "Sosta segnata", sotto: riassuntoSosta(punto), fill: Palette.corallo,
                              barra: "Sosta salvata", azione: "Annulla", secondi: 5, punto: punto.id))
            }
        case .passante:
            PassanteSheet(camminata: camminata) { punto in
                pannello = nil
                mostra(Avviso(titolo: "Passante", sotto: "0 punti, ma tanto onore.", fill: Palette.crema,
                              barra: "Passante salvato", azione: "Annulla", secondi: 5, punto: punto.id))
            }
        case .perso:
            PersoFlow(camminata: camminata, chiudi: { pannello = nil }, premium: {
                pannello = nil
                Task {
                    try? await Task.sleep(for: .milliseconds(450))
                    pannello = .premium
                }
            })
        case .nebbia:
            NebbiaSheet(camminata: camminata)
        case .squadra:
            SquadraSheet(camminata: camminata)
        case .regole:
            RegoleSheet()
        case .premium:
            PremiumSheet()
        }
    }

    // MARK: - Pezzi

    private var intestazione: some View {
        HStack(spacing: 10) {
            Button(action: esci) {
                Image(systemName: "house.fill")
                    .font(.system(size: 16, weight: .heavy))
                    .frame(width: 44, height: 44)
                    .background(Circle().fill(Palette.inchiostro.opacity(0.12)))
            }
            .accessibilityLabel("Torna alla home, il giro resta aperto")
            VStack(alignment: .leading, spacing: 0) {
                Occhiello("Alla cieca · \(risultato.totale) punti")
                Cronometro(da: camminata.iniziata, size: 26)
            }
            Spacer()
            Button { pannello = .menu } label: {
                Text("Menu")
                    .font(Rubik.extrabold.size(17))
                    .padding(.horizontal, 18)
                    .frame(height: 44)
                    .background(Capsule().fill(Palette.inchiostro))
                    .foregroundStyle(Palette.acido)
            }
        }
    }

    private var centro: some View {
        VStack(spacing: 10) {
            Titolo("Dove siamo?\nNon si sa.", size: 44, align: .center)
            HStack(alignment: .bottom, spacing: -10) {
                Arcano.oste(corpo: Palette.senape, occhi: .benda, bocca: .sorriso)
                    .frame(width: 92).rotationEffect(.degrees(-8))
                Arcano.viandante(occhi: .benda, bocca: .sorriso)
                    .frame(width: 112).padding(.bottom, 14)
                if !camminata.amici.isEmpty {
                    Arcano(corpo: Palette.lilla, cappello: .fascia, occhi: .benda, bocca: .sorriso)
                        .frame(width: 92).rotationEffect(.degrees(8))
                }
            }
            Paragrafo("\(segnati) punti segnati · il timer non si ferma mai", size: 15, weight: .semibold, align: .center)
        }
    }

    @ViewBuilder
    private var stato: some View {
        if camminata.modoCheckpoint != "mano" {
            HStack(spacing: 6) {
                Circle().fill(Palette.verde).frame(width: 10, height: 10)
                Text(statoTesto)
                    .font(Rubik.semibold.size(15))
                    .lineLimit(1)
                    .minimumScaleFactor(0.8)
            }
            .padding(.vertical, 8)
            .padding(.horizontal, 14)
            .background(Capsule().fill(Palette.crema.opacity(0.7)))
            .accessibilityElement(children: .combine)
        }
    }

    private var statoTesto: String {
        let auto = camminata.modoCheckpoint == "automatici"
        let ultimo = camminata.puntiOrdinati.last {
            $0.tipoPunto == .checkpoint || $0.tipoPunto == .checkpointAuto
        }?.quando
        var parti = [auto ? "Auto" : "Ogni \(camminata.promemoriaMinuti)'"]
        if let ultimo { parti.append("ultimo alle \(ultimo.formatted(date: .omitted, time: .shortened))") }
        if let prossimo { parti.append("prossimo alle \(prossimo.formatted(date: .omitted, time: .shortened))") }
        return parti.joined(separator: " · ")
    }

    private func riassuntoSosta(_ p: Punto) -> String {
        [p.categoria, p.nomePosto, p.voto.map { "\($0) su 5" }].compactMap { $0 }.joined(separator: " · ")
    }

    // MARK: - Checkpoint (flusso 3)

    private func avviaCheckpoint(auto: Bool) {
        guard checkpoint == nil else { return }
        guard posizione.autorizzata else {
            // senza permesso il punto si salva lo stesso, con l'ora: niente posizione, niente punti
            salva(tipo: auto ? .checkpointAuto : .checkpoint, loc: nil, sospeso: false)
            return
        }
        withAnimation { checkpoint = StatoCheckpoint(auto: auto, fase: .cerco, tentativi: 1) }
        Task { await leggiPerCheckpoint() }
    }

    private func riprovaCheckpoint() {
        guard var s = checkpoint else { return }
        s.tentativi += 1
        s.fase = .cerco
        withAnimation { checkpoint = s }
        Task { await leggiPerCheckpoint() }
    }

    @MainActor
    private func leggiPerCheckpoint() async {
        let loc = await posizione.leggi(maxSecondi: 10)
        guard let s = checkpoint, s.fase == .cerco else { return } // annullato nel frattempo
        if let loc, loc.horizontalAccuracy <= Geo.precisioneMassima {
            withAnimation { checkpoint = nil }
            salva(tipo: s.auto ? .checkpointAuto : .checkpoint, loc: loc, sospeso: false)
        } else {
            var nuovo = s
            nuovo.fase = .incerto(precisione: loc.map { Int($0.horizontalAccuracy) })
            withAnimation { checkpoint = nuovo }
            UINotificationFeedbackGenerator().notificationOccurred(.warning)
        }
    }

    private func salvaInSospeso() {
        guard let s = checkpoint else { return }
        withAnimation { checkpoint = nil }
        salva(tipo: s.auto ? .checkpointAuto : .checkpoint, loc: nil, sospeso: true)
    }

    /// Salva su disco, poi timbro (R6).
    private func salva(tipo: TipoPunto, loc: CLLocation?, sospeso: Bool) {
        let p = Punto(ordine: camminata.punti.count, tipo: tipo,
                      lat: loc?.coordinate.latitude, lon: loc?.coordinate.longitude,
                      precisione: loc?.horizontalAccuracy)
        p.inSospeso = sospeso
        db.insert(p)
        p.camminata = camminata
        do { try db.save() } catch {
            mostra(Avviso(titolo: "Non salvato", sotto: "Il telefono non ha scritto il punto. Riprova.",
                          fill: Palette.rosa, barra: "Errore di salvataggio", azione: "Ok", secondi: 4, punto: nil))
            return
        }
        let esito = Punteggio.esito(ultimo: p, in: camminata.puntiOrdinati)
        let nome = tipo == .checkpointAuto ? "Automatico" : "Checkpoint"
        switch esito {
        case .punti(let n):
            UIImpactFeedbackGenerator(style: .heavy).impactOccurred()
            mostra(Avviso(titolo: "\(nome) +\(n)", sotto: "Salvato sul telefono.", fill: Palette.acido,
                          barra: "\(nome) salvato", azione: "Annulla", secondi: 5, punto: p.id))
        case .troppoVicino:
            UIImpactFeedbackGenerator(style: .light).impactOccurred()
            mostra(Avviso(titolo: "Troppo vicino", sotto: "Meno di 200 m dall'ultimo. Salvato, 0 punti.",
                          fill: Palette.senape, barra: "0 punti", azione: "Annulla", secondi: 5, punto: p.id))
        case .inSospeso:
            UIImpactFeedbackGenerator(style: .medium).impactOccurred()
            mostra(Avviso(titolo: "In sospeso",
                          sotto: posizione.autorizzata
                              ? "L'ora è salvata. Ritentiamo da soli quando torni nell'app."
                              : "Salvato senza posizione: il permesso è spento.",
                          fill: Palette.lilla, barra: "Salvato in sospeso", azione: "Annulla", secondi: 5, punto: p.id))
        }
    }

    private func mostra(_ a: Avviso) {
        withAnimation(.spring(response: 0.35, dampingFraction: 0.55)) { avviso = a }
    }

    private func annullaUltimo(_ a: Avviso) {
        if let id = a.punto, let p = camminata.punti.first(where: { $0.id == id }) {
            db.delete(p)
            try? db.save()
        }
        withAnimation(.easeOut) { avviso = nil }
    }

    /// "Annulla ultimo punto" dal menu: anche dopo i 5 secondi. La partenza non si cancella.
    private func annullaUltimoPunto() {
        guard let ultimo = camminata.puntiOrdinati.last, ultimo.tipoPunto != .partenza else { return }
        db.delete(ultimo)
        try? db.save()
        mostra(Avviso(titolo: "Tolto", sotto: "L'ultimo punto non c'è più.", fill: Palette.crema,
                      barra: "Punto cancellato", azione: "Ok", secondi: 3, punto: nil))
    }

    /// Una notifica di checkpoint automatico toccata: si segna appena la camminata è a schermo.
    private func consumaAutomatico() {
        guard notifiche.segnaAutomatico else { return }
        notifiche.segnaAutomatico = false
        avviaCheckpoint(auto: true)
    }

    /// Punti in sospeso: si ritenta la posizione al rientro nell'app, solo se sono di pochi minuti fa
    /// (dopo, la posizione di adesso non direbbe più dov'eravate).
    @MainActor
    private func ritentaSospesi() async {
        let sospesi = camminata.punti.filter { $0.inSospeso && Date.now.timeIntervalSince($0.quando) < 300 }
        guard !sospesi.isEmpty, posizione.autorizzata, checkpoint == nil else { return }
        guard let loc = await posizione.leggi(maxSecondi: 8), loc.horizontalAccuracy <= Geo.precisioneMassima else { return }
        for p in sospesi {
            p.lat = loc.coordinate.latitude
            p.lon = loc.coordinate.longitude
            p.precisione = loc.horizontalAccuracy
            p.inSospeso = false
        }
        try? db.save()
    }
}

// MARK: - Pannello checkpoint (flusso 3)

struct StatoCheckpoint: Equatable {
    enum Fase: Equatable {
        case cerco
        case incerto(precisione: Int?)
    }
    var auto: Bool
    var fase: Fase
    var tentativi: Int
}

struct PannelloCheckpoint: View {
    let stato: StatoCheckpoint
    var annulla: () -> Void
    var riprova: () -> Void
    var salvaDopo: () -> Void

    var body: some View {
        ZStack {
            Palette.inchiostro.opacity(0.55).ignoresSafeArea()
                .onTapGesture {}
            VStack(spacing: 14) {
                switch stato.fase {
                case .cerco:
                    ProgressView()
                        .controlSize(.large)
                        .tint(Palette.inchiostro)
                        .padding(.top, 6)
                    Titolo("Cerco la\nposizione…", size: 36, align: .center)
                    Paragrafo("Al massimo 10 secondi.", size: 17, align: .center)
                    Button("Annulla", action: annulla)
                        .buttonStyle(TextLinkStyle())
                case .incerto(let precisione):
                    Arcano.passante(corpo: Palette.lilla, occhi: .grandi)
                        .frame(width: 110)
                    Titolo("Posizione\nincerta", size: 36, align: .center)
                    Paragrafo(precisione.map { "Precisione \($0) m. Prova all'aperto, lontano dai palazzi." }
                              ?? "Il GPS non ha risposto. Prova all'aperto, lontano dai palazzi.",
                              size: 17, align: .center)
                    Button("Riprova", action: riprova)
                        .buttonStyle(BigButtonStyle())
                    // il secondo tasto compare dopo 2 tentativi
                    if stato.tentativi >= 2 {
                        Button("Salva e riprova dopo", action: salvaDopo)
                            .buttonStyle(BigButtonStyle(fill: .clear, ink: Palette.inchiostro, fontSize: 18,
                                                        uppercase: false, outline: Palette.inchiostro))
                    }
                    Button("Annulla", action: annulla)
                        .buttonStyle(TextLinkStyle())
                }
            }
            .padding(24)
            .foregroundStyle(Palette.inchiostro)
            .background(RoundedRectangle(cornerRadius: 32).fill(Palette.crema))
            .padding(.horizontal, 22)
        }
    }
}
