import SwiftData
import SwiftUI
import UIKit

/// Avvio di un giro: con chi vai → percorso → checkpoint → posizione → partiti.
struct NuovoGiroFlow: View {
    var annulla: () -> Void
    var partiti: (UUID) -> Void

    @EnvironmentObject private var posizione: Posizione
    @Environment(\.modelContext) private var db

    enum Passo: Int { case conChi, percorso, checkpoint, posizione, partiti }
    @State private var passo: Passo = .conChi
    @State private var avanti = true
    @State private var bozza = BozzaGiro()
    @State private var creata: Camminata?
    @State private var salvataggio = false
    @State private var errore: String?

    var body: some View {
        ZStack {
            switch passo {
            case .conChi:
                ConChiView(bozza: $bozza, indietro: annulla, avanti: { vai(.percorso) })
                    .transition(transizione)
            case .percorso:
                PercorsoView(bozza: $bozza, indietro: { vai(.conChi, avanti: false) }, avanti: { vai(.checkpoint) })
                    .transition(transizione)
            case .checkpoint:
                CheckpointView(bozza: $bozza, indietro: { vai(.percorso, avanti: false) }, avanti: dopoCheckpoint)
                    .transition(transizione)
            case .posizione:
                PosizioneView(
                    indietro: { vai(.checkpoint, avanti: false) },
                    vaBene: {
                        Task {
                            _ = await posizione.chiediPermesso()
                            await parti()
                        }
                    },
                    nonOra: { Task { await parti() } },
                    occupato: salvataggio
                )
                .transition(transizione)
            case .partiti:
                if let creata {
                    PartitiView(camminata: creata, andiamo: { partiti(creata.id) })
                        .transition(.scale(scale: 0.9).combined(with: .opacity))
                }
            }
        }
        .alert("Non sono riuscito a salvare", isPresented: Binding(get: { errore != nil }, set: { if !$0 { errore = nil } })) {
            Button("Ok", role: .cancel) {}
        } message: {
            Text(errore ?? "")
        }
    }

    private var transizione: AnyTransition {
        .asymmetric(
            insertion: .move(edge: avanti ? .trailing : .leading),
            removal: .move(edge: avanti ? .leading : .trailing)
        )
    }

    private func vai(_ p: Passo, avanti: Bool = true) {
        self.avanti = avanti
        withAnimation(.spring(response: 0.42, dampingFraction: 0.9)) { passo = p }
    }

    private func dopoCheckpoint() {
        if posizione.autorizzata {
            Task { await parti() }
        } else {
            vai(.posizione)
        }
    }

    /// Legge il punto 0 e salva la camminata su disco PRIMA di mostrare "Partiti!" (R6).
    @MainActor
    private func parti() async {
        guard !salvataggio else { return }
        salvataggio = true
        defer { salvataggio = false }

        let loc = await posizione.leggiUnaVolta()
        let giorno = Date.now.formatted(.dateTime.weekday(.wide)).lowercased()
        let c = Camminata(
            nome: "Giro di \(giorno)",
            amici: bozza.conAmici ? bozza.amici : [],
            partenza: bozza.partenzaDaQui ? "Da qui" : bozza.partenza,
            tappe: bozza.tappe,
            arrivo: bozza.arrivo,
            modoCheckpoint: bozza.modoCheckpoint,
            promemoriaMinuti: bozza.promemoriaMinuti
        )
        db.insert(c)
        let p0 = Punto(ordine: 0, tipo: .partenza,
                       lat: loc?.coordinate.latitude, lon: loc?.coordinate.longitude,
                       precisione: loc?.horizontalAccuracy)
        p0.inSospeso = loc == nil && posizione.autorizzata
        db.insert(p0)
        p0.camminata = c
        do {
            try db.save()
        } catch {
            errore = error.localizedDescription
            return
        }
        UINotificationFeedbackGenerator().notificationOccurred(.success)
        creata = c
        vai(.partiti)

        // dopo il salvataggio: promemoria e coordinate dell'arrivo (servono alla chiusura)
        await Promemoria.programma(per: c)
        if let dove = await Mappe.cerca(bozza.arrivo, vicino: loc) {
            c.arrivoLat = dove.latitude
            c.arrivoLon = dove.longitude
            try? db.save()
        }
    }
}

// MARK: - 1 di 4 · Con chi vai?

struct ConChiView: View {
    @Binding var bozza: BozzaGiro
    var indietro: () -> Void
    var avanti: () -> Void

    @AppStorage("ultimiAmici") private var ultimiAmici = ""
    @State private var nuovoNome = ""
    @State private var chiediNome = false
    @State private var premium = false
    @AppStorage(Premium.chiave) private var isPremium = false

    private let colori: [(Color, Arcano.Cappello)] = [
        (Palette.senape, .berretto), (Palette.lilla, .fascia), (Palette.acido, .bombetta),
    ]

    var body: some View {
        Screen(bg: Palette.corallo) {
            StepHeader(label: "Nuovo giro · 1 di 4", onBack: indietro)
            Titolo("Con chi\nvai?", size: 64)
            Segmented(options: [(false, "Solo io"), (true, "Con amici")], selection: $bozza.conAmici)

            if bozza.conAmici {
                LazyVGrid(columns: Array(repeating: GridItem(.flexible(), spacing: 6), count: 3), alignment: .center, spacing: 10) {
                    ForEach(Array(bozza.amici.enumerated()), id: \.offset) { i, nome in
                        Button {
                            withAnimation { _ = bozza.amici.remove(at: i) }
                        } label: {
                            VStack(spacing: 4) {
                                Arcano(corpo: colori[i % 3].0, cappello: colori[i % 3].1, occhi: .mezzaluna, bocca: .ghigno)
                                    .frame(width: 92, height: 79)
                                Text(nome).font(Rubik.extrabold.size(17)).lineLimit(1)
                            }
                        }
                        .buttonStyle(.plain)
                        .accessibilityLabel("\(nome), tocca per togliere")
                    }
                    if isPremium || bozza.amici.count < BozzaGiro.amiciGratis {
                        Button { chiediNome = true } label: {
                            VStack(spacing: 4) {
                                Text("+")
                                    .font(Rubik.extrabold.size(40))
                                    .frame(width: 84, height: 84)
                                    .overlay(Circle().strokeBorder(Palette.inchiostro, style: StrokeStyle(lineWidth: 4, dash: [8, 6])))
                                    .padding(.bottom, 4)
                                Text("Aggiungi").font(Rubik.extrabold.size(17))
                            }
                        }
                        .buttonStyle(.plain)
                        .accessibilityLabel("Aggiungi un amico")
                    }
                }
                .transition(.opacity.combined(with: .move(edge: .top)))

                Paragrafo(isPremium ? "\(bozza.amici.count) amici · premium, senza limiti"
                                    : "\(bozza.amici.count) su \(BozzaGiro.amiciGratis) gratis", weight: .extrabold)

                if !isPremium { Button { premium = true } label: {
                    HStack(spacing: 10) {
                        VStack(alignment: .leading, spacing: 2) {
                            Text("Dalla 4ª persona").font(Rubik.extrabold.size(18))
                            Text("Tocca per sapere com'è il premium").font(Rubik.medium.size(15))
                        }
                        Spacer()
                        Stella(text: "Pro", fill: Palette.rosa, size: 56, fontSize: 15, angle: 12)
                    }
                    .padding(.vertical, 12)
                    .padding(.horizontal, 16)
                    .overlay(RoundedRectangle(cornerRadius: 24).strokeBorder(Palette.inchiostro, style: StrokeStyle(lineWidth: 3, dash: [8, 6])))
                    .contentShape(Rectangle())
                }
                .buttonStyle(.plain) }
            } else {
                Arcano.viandante(corpo: Palette.senape)
                    .frame(width: 180)
                    .padding(.top, 20)
                Paragrafo("Da solo si sbaglia strada in pace.", size: 18, weight: .semibold, align: .center)
            }

            Spacer(minLength: 0)
            if bozza.conAmici && !ultimiAmici.isEmpty && bozza.amici.isEmpty {
                Button("Stessi dell'ultima volta") {
                    withAnimation { bozza.amici = ultimiAmici.split(separator: "|").map(String.init) }
                }
                .buttonStyle(PillStyle(fullWidth: true))
            }
            Button("Avanti") {
                if bozza.conAmici && !bozza.amici.isEmpty { ultimiAmici = bozza.amici.joined(separator: "|") }
                avanti()
            }
            .buttonStyle(BigButtonStyle())
        }
        .alert("Chi viene?", isPresented: $chiediNome) {
            TextField("Nome o soprannome", text: $nuovoNome)
            Button("Aggiungi") {
                let n = nuovoNome.trimmingCharacters(in: .whitespaces)
                if !n.isEmpty { withAnimation { bozza.amici.append(n) } }
                nuovoNome = ""
            }
            Button("Annulla", role: .cancel) { nuovoNome = "" }
        }
        .sheet(isPresented: $premium) { PremiumSheet() }
    }
}

// MARK: - 2 di 4 · Da dove parti?

struct PercorsoView: View {
    @Binding var bozza: BozzaGiro
    var indietro: () -> Void
    var avanti: () -> Void

    @State private var nuovaTappa = ""
    @State private var chiediTappa = false
    @FocusState private var focus: Campo?
    enum Campo { case partenza, arrivo }

    private var puoiAndare: Bool {
        !bozza.arrivo.trimmingCharacters(in: .whitespaces).isEmpty &&
            (bozza.partenzaDaQui || !bozza.partenza.trimmingCharacters(in: .whitespaces).isEmpty)
    }

    var body: some View {
        Screen(bg: Palette.crema, grain: true, spacing: 12) {
            StepHeader(label: "Nuovo giro · 2 di 4", onBack: indietro)
            HStack(alignment: .bottom) {
                Titolo("Da dove\nparti?", size: 52)
                Arcano.passante(corpo: Palette.verde).frame(width: 88)
            }
            Segmented(options: [(true, "Da qui"), (false, "Scegli")], selection: $bozza.partenzaDaQui,
                      track: Palette.inchiostro.opacity(0.08))
            if !bozza.partenzaDaQui {
                CampoTesto(placeholder: "Scrivi da dove parti…", testo: $bozza.partenza)
                    .focused($focus, equals: .partenza)
                    .transition(.opacity.combined(with: .move(edge: .top)))
            }

            VStack(alignment: .leading, spacing: 10) {
                Occhiello("Tappe · facoltative")
                ForEach(Array(bozza.tappe.enumerated()), id: \.offset) { i, t in
                    HStack {
                        Text("\(i + 1) · \(t)").font(Rubik.bold.size(17))
                        Spacer()
                        Button {
                            withAnimation { _ = bozza.tappe.remove(at: i) }
                        } label: {
                            Image(systemName: "xmark").font(.system(size: 14, weight: .heavy))
                                .frame(width: 32, height: 32)
                        }
                        .accessibilityLabel("Togli \(t)")
                    }
                    .padding(.vertical, 9)
                    .padding(.leading, 18)
                    .padding(.trailing, 8)
                    .background(RoundedRectangle(cornerRadius: 22).fill(.white))
                }
                Button { chiediTappa = true } label: {
                    Text("+ Aggiungi tappa")
                        .frame(maxWidth: .infinity, alignment: .leading)
                }
                .buttonStyle(PillStyle(fill: .clear, fullWidth: true))
                .overlay(Capsule().strokeBorder(Palette.inchiostro, style: StrokeStyle(lineWidth: 3, dash: [8, 6])))
            }
            .padding(16)
            .background(RoundedRectangle(cornerRadius: 28).fill(Palette.senape))

            VStack(alignment: .leading, spacing: 10) {
                Occhiello("Dove arrivi?")
                CampoTesto(placeholder: "Scrivi un posto…", testo: $bozza.arrivo)
                    .focused($focus, equals: .arrivo)
                Paragrafo("Serve per il percorso e per chiudere il giro.", size: 15)
            }
            .padding(16)
            .foregroundStyle(Palette.crema)
            .background(RoundedRectangle(cornerRadius: 28).fill(Palette.blu))

            Spacer(minLength: 0)
            Button("Avanti") { focus = nil; avanti() }
                .buttonStyle(BigButtonStyle(fill: puoiAndare ? Palette.inchiostro : Palette.inchiostro.opacity(0.3)))
                .disabled(!puoiAndare)
        }
        .scrollDismissesKeyboard(.interactively)
        .alert("Nuova tappa", isPresented: $chiediTappa) {
            TextField("Un bar, una piazza…", text: $nuovaTappa)
            Button("Aggiungi") {
                let t = nuovaTappa.trimmingCharacters(in: .whitespaces)
                if !t.isEmpty { withAnimation { bozza.tappe.append(t) } }
                nuovaTappa = ""
            }
            Button("Annulla", role: .cancel) { nuovaTappa = "" }
        }
    }
}

struct CampoTesto: View {
    let placeholder: String
    @Binding var testo: String

    var body: some View {
        TextField("", text: $testo, prompt: Text(placeholder).foregroundStyle(Palette.grigio))
            .font(Rubik.bold.size(17))
            .foregroundStyle(Palette.inchiostro)
            .padding(.vertical, 15)
            .padding(.horizontal, 18)
            .background(RoundedRectangle(cornerRadius: 22).fill(.white))
            .submitLabel(.done)
    }
}

// MARK: - 3 di 4 · Come segni i checkpoint?

struct CheckpointView: View {
    @Binding var bozza: BozzaGiro
    var indietro: () -> Void
    var avanti: () -> Void
    @State private var premium = false
    @AppStorage(Premium.chiave) private var isPremium = false

    var body: some View {
        Screen(bg: Palette.verde, ink: Palette.crema, spacing: 12) {
            StepHeader(label: "Nuovo giro · 3 di 4", ink: Palette.crema, onBack: indietro)
            Titolo("Come segni i\ncheckpoint?", size: 42)
            Arcano.oste(corpo: Palette.acido, occhi: .grandi, bocca: .piatta)
                .frame(width: 130)
                .padding(.vertical, -4)

            Opzione(titolo: "A mano", sotto: "Tocchi tu quando vuoi", fill: Palette.acido,
                    scelta: bozza.modoCheckpoint == "mano") { scegli("mano") }

            VStack(alignment: .leading, spacing: 10) {
                Button { scegli("promemoria") } label: {
                    HStack {
                        VStack(alignment: .leading, spacing: 0) {
                            Text("Promemoria").font(Rubik.extrabold.size(20))
                            Text("Una notifica che vibra ogni").font(Rubik.medium.size(16))
                        }
                        Spacer()
                        Pallino(pieno: bozza.modoCheckpoint == "promemoria")
                    }
                    .contentShape(Rectangle())
                }
                .buttonStyle(.plain)
                HStack(spacing: 6) {
                    ForEach([5, 10, 15], id: \.self) { m in
                        let attivo = bozza.modoCheckpoint == "promemoria" && bozza.promemoriaMinuti == m
                        Button("\(m)'") {
                            bozza.promemoriaMinuti = m
                            scegli("promemoria")
                        }
                        .buttonStyle(PillStyle(fill: attivo ? Palette.inchiostro : .white,
                                               ink: attivo ? Palette.crema : Palette.inchiostro, fullWidth: true))
                    }
                }
            }
            .padding(.vertical, 14)
            .padding(.horizontal, 18)
            .foregroundStyle(Palette.inchiostro)
            .background(RoundedRectangle(cornerRadius: 26).fill(bozza.modoCheckpoint == "promemoria" ? Palette.acido : Palette.crema))
            .overlay(RoundedRectangle(cornerRadius: 26).strokeBorder(Palette.inchiostro, lineWidth: bozza.modoCheckpoint == "promemoria" ? 4 : 0))

            Button {
                if isPremium { scegli("automatici") } else { premium = true }
            } label: {
                HStack(spacing: 8) {
                    VStack(alignment: .leading, spacing: 2) {
                        Text("Automatici").font(Rubik.extrabold.size(20))
                        Text(isPremium ? "Una notifica: la tocchi e il punto si segna" : "Notifica da toccare · premium")
                            .font(Rubik.medium.size(15))
                    }
                    Spacer()
                    if isPremium {
                        Pallino(pieno: bozza.modoCheckpoint == "automatici")
                    } else {
                        Stella(text: "Pro", fill: Palette.rosa, size: 58, fontSize: 15, angle: 12)
                    }
                }
                .padding(.vertical, 12)
                .padding(.leading, 18)
                .padding(.trailing, 14)
                .foregroundStyle(Palette.inchiostro)
                .background(RoundedRectangle(cornerRadius: 26).fill(bozza.modoCheckpoint == "automatici" ? Palette.acido : Palette.lilla))
                .overlay(RoundedRectangle(cornerRadius: 26).strokeBorder(Palette.inchiostro, lineWidth: bozza.modoCheckpoint == "automatici" ? 4 : 0))
            }
            .buttonStyle(.plain)

            Spacer(minLength: 0)
            Button("Avanti", action: avanti)
                .buttonStyle(BigButtonStyle(fill: Palette.crema, ink: Palette.inchiostro))
        }
        .sheet(isPresented: $premium) { PremiumSheet() }
    }

    private func scegli(_ m: String) {
        withAnimation(.spring(response: 0.3, dampingFraction: 0.8)) { bozza.modoCheckpoint = m }
        UISelectionFeedbackGenerator().selectionChanged()
    }
}

struct Pallino: View {
    var pieno: Bool
    var body: some View {
        Circle()
            .fill(pieno ? Palette.inchiostro : .clear)
            .overlay(Circle().strokeBorder(Palette.inchiostro, lineWidth: 3))
            .frame(width: 26, height: 26)
    }
}

struct Opzione: View {
    let titolo: String
    let sotto: String
    let fill: Color
    let scelta: Bool
    let azione: () -> Void

    var body: some View {
        Button(action: azione) {
            HStack {
                VStack(alignment: .leading, spacing: 2) {
                    Text(titolo).font(Rubik.extrabold.size(20))
                    Text(sotto).font(Rubik.medium.size(16))
                }
                Spacer()
                Pallino(pieno: scelta)
            }
            .padding(.vertical, 14)
            .padding(.horizontal, 18)
            .foregroundStyle(Palette.inchiostro)
            .background(RoundedRectangle(cornerRadius: 26).fill(scelta ? fill : Palette.crema))
            .overlay(RoundedRectangle(cornerRadius: 26).strokeBorder(Palette.inchiostro, lineWidth: scelta ? 4 : 0))
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .accessibilityAddTraits(scelta ? .isSelected : [])
    }
}

// MARK: - 4 di 4 · Ci serve la posizione

struct PosizioneView: View {
    var indietro: () -> Void
    var vaBene: () -> Void
    var nonOra: () -> Void
    var occupato: Bool
    @EnvironmentObject private var posizione: Posizione

    var body: some View {
        Screen(bg: Palette.blu, ink: Palette.crema) {
            StepHeader(label: "Nuovo giro · 4 di 4", ink: Palette.crema, onBack: indietro)
            ZStack {
                Blob().fill(Palette.rosa).frame(width: 320, height: 300)
                Arcano.passante().frame(width: 190)
            }
            .frame(height: 300)
            Titolo("Ci serve la\nposizione", size: 44, align: .center)
            Paragrafo(posizione.negata
                      ? "Hai detto no alla posizione. Si parte lo stesso, ma senza punti sulla mappa finale. Puoi cambiare idea da Impostazioni."
                      : "La leggiamo solo quando segni un punto. Mai in sottofondo, tranne gli automatici premium. E niente mappa: solo testo.",
                      size: 18, align: .center)
            Spacer(minLength: 0)
            if posizione.negata {
                Button("Apri Impostazioni") {
                    if let url = URL(string: UIApplication.openSettingsURLString) { UIApplication.shared.open(url) }
                }
                .buttonStyle(BigButtonStyle(fill: Palette.acido, ink: Palette.inchiostro))
                Button("Parti lo stesso", action: nonOra)
                    .buttonStyle(TextLinkStyle(ink: Palette.crema))
            } else {
                Button(action: vaBene) {
                    if occupato { ProgressView().tint(Palette.inchiostro) } else { Text("Va bene") }
                }
                .buttonStyle(BigButtonStyle(fill: Palette.acido, ink: Palette.inchiostro))
                .disabled(occupato)
                Button("Non ora", action: nonOra)
                    .buttonStyle(TextLinkStyle(ink: Palette.crema))
                    .disabled(occupato)
            }
        }
    }
}

/// La macchia morbida dietro al personaggio.
struct Blob: Shape {
    func path(in rect: CGRect) -> Path {
        let sx = rect.width / 300, sy = rect.height / 280
        func p(_ x: CGFloat, _ y: CGFloat) -> CGPoint { CGPoint(x: rect.minX + x * sx, y: rect.minY + y * sy) }
        var path = Path()
        path.move(to: p(150, 14))
        path.addCurve(to: p(250, 110), control1: p(206, 10), control2: p(214, 70))
        path.addCurve(to: p(196, 262), control1: p(292, 156), control2: p(276, 252))
        path.addCurve(to: p(36, 230), control1: p(140, 270), control2: p(70, 274))
        path.addCurve(to: p(70, 98), control1: p(2, 186), control2: p(34, 132))
        path.addCurve(to: p(150, 14), control1: p(102, 66), control2: p(104, 18))
        path.closeSubpath()
        return path
    }
}

// MARK: - Partiti!

struct PartitiView: View {
    let camminata: Camminata
    var andiamo: () -> Void
    @State private var entrata = false

    var body: some View {
        Screen(bg: Palette.acido, spacing: 14) {
            HStack {
                Occhiello(camminata.nome)
                Spacer()
                Cronometro(da: camminata.iniziata, size: 28)
            }
            .frame(height: 44)
            Spacer(minLength: 0)
            Stella(text: "Par-\ntiti!", fill: Palette.corallo, size: 300, fontSize: 62, angle: -8)
                .scaleEffect(entrata ? 1 : 0.3)
                .rotationEffect(.degrees(entrata ? 0 : -30))
            HStack(alignment: .bottom, spacing: 0) {
                Arcano.oste(corpo: Palette.senape, occhi: .benda, bocca: .sorriso)
                    .frame(width: 104).rotationEffect(.degrees(-10))
                Arcano.viandante(occhi: .benda, bocca: .sorriso)
                    .frame(width: 124).padding(.bottom, 22)
                Arcano(corpo: Palette.lilla, cappello: .fascia, occhi: .benda, bocca: .sorriso)
                    .frame(width: 104).rotationEffect(.degrees(10))
            }
            .padding(.top, -30)
            .offset(y: entrata ? 0 : 40)
            .opacity(entrata ? 1 : 0)
            Paragrafo(camminata.punti.first?.lat == nil
                      ? "Punto 0 salvato, senza posizione. Da qui in poi, alla cieca."
                      : "Punto 0 salvato. Da qui in poi, alla cieca.",
                      size: 18, weight: .bold, align: .center)
            Spacer(minLength: 0)
            Button("Andiamo", action: andiamo)
                .buttonStyle(BigButtonStyle(fill: Palette.inchiostro, ink: Palette.acido))
        }
        .onAppear {
            withAnimation(.spring(response: 0.55, dampingFraction: 0.55)) { entrata = true }
        }
    }
}

/// Timer che corre sempre (niente pausa).
struct Cronometro: View {
    let da: Date
    var size: CGFloat = 28

    var body: some View {
        TimelineView(.periodic(from: .now, by: 1)) { ctx in
            let s = max(0, Int(ctx.date.timeIntervalSince(da)))
            Text(String(format: "%d:%02d:%02d", s / 3600, (s / 60) % 60, s % 60))
                .font(Rubik.black.size(size))
                .monospacedDigit()
        }
        .accessibilityLabel("Tempo del giro")
    }
}
