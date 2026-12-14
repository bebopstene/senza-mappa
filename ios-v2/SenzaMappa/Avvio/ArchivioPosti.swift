import MapKit
import SwiftData
import SwiftUI

/// Archivio dei giri chiusi, sul telefono. Un tap riapre riepilogo, mappa e carta.
struct ArchivioSheet: View {
    var apri: (UUID) -> Void
    @Query(filter: #Predicate<Camminata> { $0.chiusa != nil }, sort: \Camminata.iniziata, order: .reverse)
    private var chiuse: [Camminata]
    @Environment(\.modelContext) private var db
    @Environment(\.dismiss) private var dismiss
    @State private var daCancellare: Camminata?

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 12) {
                HStack {
                    Occhiello("Archivio")
                    Spacer()
                    Button("Chiudi") { dismiss() }.buttonStyle(TextLinkStyle())
                }
                Titolo("I vostri\ngiri", size: 50)
                if chiuse.isEmpty {
                    Paragrafo("Ancora niente. Chiudi un giro e lo trovi qui, con la sua carta.", size: 18)
                        .padding(.top, 20)
                }
                ForEach(chiuse) { c in
                    let r = Punteggio.calcola(c)
                    Button { apri(c.id) } label: {
                        VStack(alignment: .leading, spacing: 4) {
                            HStack {
                                Text(c.nome).font(Rubik.extrabold.size(19))
                                Spacer()
                                Text("\(r.totale) punti").font(Rubik.black.size(18))
                            }
                            Text("\(c.iniziata.formatted(.dateTime.weekday(.abbreviated).day().month(.abbreviated))) · \(Punteggio.km(r.metri)) · \(r.soste) soste")
                                .font(Rubik.medium.size(15))
                        }
                        .padding(16)
                        .background(RoundedRectangle(cornerRadius: 24).fill(Palette.crema))
                    }
                    .buttonStyle(.plain)
                    .contextMenu {
                        Button("Cancella il giro", role: .destructive) { daCancellare = c }
                    }
                }
                if !chiuse.isEmpty {
                    Paragrafo("Tieni premuto un giro per cancellarlo.", size: 14).opacity(0.7)
                }
            }
            .padding(22)
        }
        .foregroundStyle(Palette.inchiostro)
        .background(Palette.lilla.ignoresSafeArea())
        .presentationCornerRadius(32)
        .confirmationDialog("Cancellare \(daCancellare?.nome ?? "il giro")?", isPresented: Binding(
            get: { daCancellare != nil }, set: { if !$0 { daCancellare = nil } }
        ), titleVisibility: .visible) {
            Button("Cancella per sempre", role: .destructive) {
                if let c = daCancellare { db.delete(c); try? db.save() }
                daCancellare = nil
            }
        } message: {
            Text("Punti, foto e percorso spariscono da questo telefono.")
        }
    }
}

/// I posti: dove vi siete fermati e quelli da provare. Niente mappa qui (si vede solo a giro chiuso).
struct PostiSheet: View {
    @Query(sort: \Posto.primaVolta, order: .reverse) private var posti: [Posto]
    @Query(filter: #Predicate<Camminata> { $0.chiusa == nil }) private var aperte: [Camminata]
    @Environment(\.modelContext) private var db
    @Environment(\.dismiss) private var dismiss
    @EnvironmentObject private var posizione: Posizione
    @State private var nuovo = ""
    @State private var cerco = false
    @State private var errore: String?

    private var visti: [Posto] { posti.filter { $0.visite > 0 } }
    private var daProvare: [Posto] { posti.filter { $0.daProvare && $0.visite == 0 } }

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 12) {
                HStack {
                    Occhiello("I posti")
                    Spacer()
                    Button("Chiudi") { dismiss() }.buttonStyle(TextLinkStyle())
                }
                Titolo("Dove vi\nsiete fermati", size: 46)

                // Regola R4: durante un giro aperto niente mappa, nemmeno qui.
                if !aperte.isEmpty {
                    Paragrafo("C'è un giro aperto: la mappa dei posti torna quando lo chiudi.", size: 16)
                        .padding(16)
                        .frame(maxWidth: .infinity, alignment: .leading)
                        .background(RoundedRectangle(cornerRadius: 22).fill(Palette.crema))
                } else if !posti.isEmpty {
                    MappaPosti(posti: posti)
                        .frame(height: 300)
                        .clipShape(RoundedRectangle(cornerRadius: 28))
                        .overlay(RoundedRectangle(cornerRadius: 28).strokeBorder(Palette.inchiostro, lineWidth: 3))
                    HStack(spacing: 14) {
                        PallinoLegenda(colore: Palette.corallo, testo: "Visti")
                        PallinoLegenda(colore: .white, testo: "Da provare", tratteggio: true)
                    }
                }

                Occhiello("Da provare")
                HStack(spacing: 8) {
                    CampoTesto(placeholder: "Un posto che ti hanno consigliato…", testo: $nuovo)
                    Button {
                        Task { await aggiungi() }
                    } label: {
                        if cerco { ProgressView().tint(Palette.crema) } else { Text("Aggiungi") }
                    }
                    .buttonStyle(PillStyle(fill: Palette.inchiostro, ink: Palette.crema))
                    .disabled(cerco)
                }
                if let errore { Paragrafo(errore, size: 15) }
                ForEach(daProvare) { p in
                    riga(p, sotto: "Da provare")
                }

                Occhiello("Visti").padding(.top, 8)
                if visti.isEmpty {
                    Paragrafo("Ancora nessuna sosta. Il primo bar non si scorda mai.", size: 17)
                }
                ForEach(visti) { p in
                    riga(p, sotto: "\(p.categoria) · \(p.visite == 1 ? "una volta" : "\(p.visite) volte")")
                }
            }
            .padding(22)
        }
        .foregroundStyle(Palette.inchiostro)
        .background(Palette.senape.ignoresSafeArea())
        .presentationCornerRadius(32)
    }

    private func riga(_ p: Posto, sotto: String) -> some View {
        VStack(alignment: .leading, spacing: 2) {
            Text(p.nome).font(Rubik.extrabold.size(18))
            Text(sotto).font(Rubik.medium.size(15))
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(16)
        .background(RoundedRectangle(cornerRadius: 22).fill(Palette.crema))
        .contextMenu {
            Button("Togli", role: .destructive) { db.delete(p); try? db.save() }
        }
    }

    @MainActor
    private func aggiungi() async {
        let nome = nuovo.trimmingCharacters(in: .whitespaces)
        guard !nome.isEmpty else { return }
        cerco = true
        defer { cerco = false }
        errore = nil
        // serve una posizione per riconoscerlo quando ci passate: si cerca il nome con Apple Maps
        let qui = await posizione.leggi(maxSecondi: 5)
        guard let dove = await Mappe.cerca(nome, vicino: qui) else {
            errore = "Non l'ho trovato. Prova con nome e città."
            return
        }
        let p = Posto(nome: nome, categoria: CategoriaSosta.altro.rawValue, lat: dove.latitude, lon: dove.longitude)
        p.visite = 0
        p.daProvare = true
        db.insert(p)
        try? db.save()
        nuovo = ""
    }
}


/// Tutti i posti sulla mappa: visti con il numero di visite, da provare tratteggiati.
struct MappaPosti: View {
    let posti: [Posto]

    var body: some View {
        Map(initialPosition: .automatic) {
            ForEach(posti) { p in
                Annotation("", coordinate: CLLocationCoordinate2D(latitude: p.lat, longitude: p.lon), anchor: .center) {
                    PinPosto(posto: p)
                }
                .annotationTitles(.hidden)
            }
        }
        .mapStyle(.standard(elevation: .flat, emphasis: .muted, pointsOfInterest: .excludingAll, showsTraffic: false))
    }
}

struct PinPosto: View {
    let posto: Posto

    var body: some View {
        let visto = posto.visite > 0
        VStack(spacing: 3) {
            ZStack {
                Circle().fill(visto ? Palette.corallo : .white)
                if visto {
                    Circle().strokeBorder(Palette.inchiostro, lineWidth: 3)
                    Text("\(posto.visite)").font(Rubik.black.size(15))
                } else {
                    Circle().strokeBorder(Palette.inchiostro, style: StrokeStyle(lineWidth: 3, dash: [4, 3]))
                    Image(systemName: "star.fill").font(.system(size: 12, weight: .bold))
                }
            }
            .foregroundStyle(Palette.inchiostro)
            .frame(width: 32, height: 32)
            .padding(3)
            .background(Circle().fill(.white))
            Text(posto.nome)
                .font(Rubik.bold.size(12))
                .lineLimit(1)
                .padding(.horizontal, 8).padding(.vertical, 3)
                .background(Capsule().fill(Palette.crema))
                .overlay(Capsule().strokeBorder(Palette.inchiostro, lineWidth: 1.5))
                .foregroundStyle(Palette.inchiostro)
        }
        .accessibilityElement(children: .combine)
        .accessibilityLabel(visto ? "\(posto.nome), visto \(posto.visite) volte" : "\(posto.nome), da provare")
    }
}

struct PallinoLegenda: View {
    let colore: Color
    let testo: String
    var tratteggio = false

    var body: some View {
        HStack(spacing: 6) {
            Circle().fill(colore)
                .overlay(Circle().strokeBorder(Palette.inchiostro,
                                               style: StrokeStyle(lineWidth: 2, dash: tratteggio ? [3, 2] : [])))
                .frame(width: 16, height: 16)
            Text(testo).font(Rubik.bold.size(15))
        }
    }
}
