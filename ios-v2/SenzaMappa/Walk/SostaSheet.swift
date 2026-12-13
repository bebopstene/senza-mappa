import CoreLocation
import PhotosUI
import SwiftData
import SwiftUI
import UIKit

/// Flusso 4 · Sosta in un solo foglio: che posto è, dove siete, voto, foto facoltativa.
/// Niente contatori di consumo (linea guida Apple 1.4.3): la sosta vale per il posto, non per cosa bevete.
struct SostaSheet: View {
    let camminata: Camminata
    var fatto: (Punto) -> Void

    @EnvironmentObject private var posizione: Posizione
    @EnvironmentObject private var rete: Rete
    @Environment(\.modelContext) private var db
    @Environment(\.dismiss) private var dismiss

    @State private var categoria: CategoriaSosta = .bar
    @State private var nome = ""
    @State private var voto: Int?
    @State private var foto: Data?
    /// Anteprima già decodificata: non si ridecodifica il JPEG a ogni aggiornamento della vista.
    @State private var anteprima: UIImage?
    @State private var loc: CLLocation?
    @State private var cercando = true
    @State private var vicini: [String] = []
    @State private var giaVisto: Posto?
    @State private var scartati: Set<String> = []
    @State private var galleria: PhotosPickerItem?
    @State private var fotocamera = false
    @State private var salvo = false
    @FocusState private var scrivo: Bool

    private var numero: Int { camminata.punti.filter { $0.tipoPunto == .sosta }.count + 1 }

    private var proposte: [String] {
        var lista: [String] = []
        if let giaVisto { lista.append(giaVisto.nome) }
        lista += vicini.filter { !lista.contains($0) }
        return Array(lista.filter { !scartati.contains($0) }.prefix(3))
    }

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 14) {
                HStack {
                    Occhiello("Sosta n. \(numero)")
                    Spacer()
                    Cronometro(da: camminata.iniziata, size: 20)
                }
                .padding(.top, 6)
                HStack(alignment: .bottom) {
                    Titolo("So-\nsta!", size: 64)
                    Arcano.oste().frame(width: 110)
                }

                Occhiello("Dove vi siete fermati?")
                LazyVGrid(columns: [GridItem(.adaptive(minimum: 96), spacing: 8)], spacing: 8) {
                    ForEach(CategoriaSosta.allCases) { c in
                        Button(c.rawValue) {
                            withAnimation(.spring(response: 0.3)) { categoria = c }
                            UISelectionFeedbackGenerator().selectionChanged()
                        }
                        .buttonStyle(PillStyle(fill: categoria == c ? Palette.inchiostro : .white,
                                               ink: categoria == c ? Palette.crema : Palette.inchiostro,
                                               fullWidth: true))
                        .accessibilityAddTraits(categoria == c ? .isSelected : [])
                    }
                }

                nomePosto

                HStack {
                    Occhiello("Voto · facoltativo")
                    Spacer()
                    Text(voto.map { "\($0) su 5" } ?? "Tocca un numero")
                        .font(Rubik.bold.size(15))
                        .opacity(voto == nil ? 0.55 : 1)
                }
                VotoSosta(voto: $voto)

                fotoBlocco

                Button {
                    Task { await salva() }
                } label: {
                    if salvo { ProgressView().tint(Palette.crema) } else { Text("Segna la sosta") }
                }
                .buttonStyle(BigButtonStyle())
                .disabled(salvo)
                .padding(.top, 6)

                Button("Lascia stare") {
                    posizione.annulla()
                    dismiss()
                }
                .buttonStyle(TextLinkStyle())
                .frame(maxWidth: .infinity)
            }
            .padding(22)
        }
        .scrollDismissesKeyboard(.interactively)
        .foregroundStyle(Palette.inchiostro)
        .background(Palette.crema.ignoresSafeArea())
        .presentationDetents([.large])
        .presentationCornerRadius(32)
        .task { await cercaPosto() }
        .onChange(of: galleria) { _, item in
            Task {
                if let data = try? await item?.loadTransferable(type: Data.self) {
                    // fuori dal thread principale: ridurre una foto da 12 MP faceva scattare l'interfaccia
                    let piccola = await Task.detached(priority: .userInitiated) { Foto.comprimi(data) }.value
                    imposta(piccola)
                }
            }
        }
        .fullScreenCover(isPresented: $fotocamera) {
            Fotocamera { img in
                fotocamera = false
                guard let img else { return }
                Task {
                    let piccola = await Task.detached(priority: .userInitiated) { Foto.comprimi(img) }.value
                    imposta(piccola)
                }
            }
            .ignoresSafeArea()
        }
    }

    // MARK: - Nome del posto

    @ViewBuilder
    private var nomePosto: some View {
        VStack(alignment: .leading, spacing: 10) {
            Occhiello(proposte.isEmpty ? "Come si chiama?" : "Trovato qui vicino")
            if cercando && proposte.isEmpty {
                HStack(spacing: 8) {
                    ProgressView().tint(Palette.inchiostro)
                    Text("Guardo cosa c'è qui intorno…").font(Rubik.medium.size(16))
                }
            }
            ForEach(proposte, id: \.self) { p in
                HStack(spacing: 8) {
                    Button {
                        nome = p
                        scrivo = false
                    } label: {
                        HStack {
                            Text(p).font(Rubik.bold.size(17)).lineLimit(1)
                            Spacer()
                            if nome == p { Image(systemName: "checkmark").font(.system(size: 15, weight: .black)) }
                        }
                        .padding(.vertical, 13).padding(.horizontal, 18)
                        .background(RoundedRectangle(cornerRadius: 22).fill(nome == p ? Palette.acido : .white))
                    }
                    .buttonStyle(.plain)
                    Button("Non è lui") {
                        withAnimation { _ = scartati.insert(p) }
                        if nome == p { nome = "" }
                    }
                    .font(Rubik.semibold.size(14))
                    .buttonStyle(.plain)
                    .frame(minHeight: 44)
                }
            }
            CampoTesto(placeholder: "Scrivi il nome…", testo: $nome)
                .focused($scrivo)
            if !rete.online {
                Paragrafo("Nessuna rete: scrivi il nome. Il posto si riconosce dopo, se è entro 40 m da uno già visto.", size: 15)
            }
        }
        .padding(16)
        .background(RoundedRectangle(cornerRadius: 28).fill(Palette.senape.opacity(0.55)))
    }

    // MARK: - Foto

    @ViewBuilder
    private var fotoBlocco: some View {
        VStack(alignment: .leading, spacing: 10) {
            Occhiello("Una foto? · facoltativa")
            if foto != nil, let img = anteprima {
                ZStack(alignment: .topTrailing) {
                    Image(uiImage: img)
                        .resizable()
                        .scaledToFill()
                        .frame(height: 200)
                        .frame(maxWidth: .infinity)
                        .clipShape(RoundedRectangle(cornerRadius: 24))
                    Button {
                        self.foto = nil
                        galleria = nil
                    } label: {
                        Image(systemName: "xmark")
                            .font(.system(size: 14, weight: .heavy))
                            .frame(width: 40, height: 40)
                            .background(Circle().fill(Palette.crema))
                    }
                    .padding(10)
                    .accessibilityLabel("Togli la foto")
                }
            } else {
                HStack(spacing: 8) {
                    if UIImagePickerController.isSourceTypeAvailable(.camera) {
                        Button("Scatta") { fotocamera = true }
                            .buttonStyle(PillStyle(fill: Palette.lilla, fullWidth: true))
                    }
                    PhotosPicker(selection: $galleria, matching: .images) {
                        Text("Dalla galleria")
                            .font(Rubik.bold.size(17))
                            .padding(.vertical, 12)
                            .frame(maxWidth: .infinity, minHeight: 46)
                            .background(Capsule().fill(.white))
                    }
                    .buttonStyle(.plain)
                }
            }
        }
    }

    // MARK: - Azioni

    @MainActor
    private func cercaPosto() async {
        cercando = true
        defer { cercando = false }
        guard posizione.autorizzata else { return }
        guard let l = await posizione.leggi(maxSecondi: 8) else { return }
        loc = l
        if let g = Posti.giaVisto(lat: l.coordinate.latitude, lon: l.coordinate.longitude, db: db) {
            giaVisto = g
            if nome.isEmpty { nome = g.nome }
            if let c = CategoriaSosta(salvata: g.categoria) { categoria = c }
        }
        if rete.online {
            vicini = await Mappe.postiVicini(l)
            if nome.isEmpty, let primo = vicini.first { nome = primo }
        }
    }

    /// Salva su disco prima di chiudere il foglio e mostrare il timbro (R6).
    @MainActor
    private func salva() async {
        salvo = true
        defer { salvo = false }
        // la lettura partita all'apertura potrebbe essere ancora in corso: al massimo 3 s ancora
        var attesa = 0
        while loc == nil && posizione.cerco && attesa < 12 {
            try? await Task.sleep(for: .milliseconds(250))
            attesa += 1
        }
        let l = loc
        let nomeFinale = nome.trimmingCharacters(in: .whitespaces).isEmpty
            ? "\(categoria.rawValue) senza nome"
            : nome.trimmingCharacters(in: .whitespaces)
        let p = Punto(ordine: camminata.punti.count, tipo: .sosta,
                      lat: l?.coordinate.latitude, lon: l?.coordinate.longitude, precisione: l?.horizontalAccuracy)
        p.inSospeso = l == nil && posizione.autorizzata
        p.categoria = categoria.rawValue
        p.nomePosto = nomeFinale
        p.voto = voto
        p.foto = foto
        if let l {
            let posto = Posti.trovaOCrea(nome: nomeFinale, categoria: categoria.rawValue,
                                         lat: l.coordinate.latitude, lon: l.coordinate.longitude, db: db)
            p.postoId = posto.id
        }
        db.insert(p)
        p.camminata = camminata
        do {
            try db.save()
        } catch {
            return
        }
        posizione.annulla()
        UINotificationFeedbackGenerator().notificationOccurred(.success)
        fatto(p)
    }
}

// MARK: - Foto

extension SostaSheet {
    fileprivate func imposta(_ dati: Data?) {
        foto = dati
        anteprima = dati.flatMap { UIImage(data: $0) }
    }
}

enum Foto {
    /// JPEG al 70%, lato lungo massimo 1600 px: abbastanza per la carta del giro.
    static func comprimi(_ data: Data) -> Data? {
        guard let img = UIImage(data: data) else { return nil }
        return comprimi(img)
    }

    static func comprimi(_ img: UIImage) -> Data? {
        let lato: CGFloat = 1600
        let scala = min(1, lato / max(img.size.width, img.size.height))
        let size = CGSize(width: img.size.width * scala, height: img.size.height * scala)
        let formato = UIGraphicsImageRendererFormat()
        formato.scale = 1
        let ridotta = UIGraphicsImageRenderer(size: size, format: formato).image { _ in
            img.draw(in: CGRect(origin: .zero, size: size))
        }
        return ridotta.jpegData(compressionQuality: 0.7)
    }
}

/// Fotocamera di sistema.
struct Fotocamera: UIViewControllerRepresentable {
    var fine: (UIImage?) -> Void

    func makeUIViewController(context: Context) -> UIImagePickerController {
        let p = UIImagePickerController()
        p.sourceType = .camera
        p.delegate = context.coordinator
        return p
    }

    func updateUIViewController(_ uiViewController: UIImagePickerController, context: Context) {}

    func makeCoordinator() -> Coordinator { Coordinator(fine: fine) }

    final class Coordinator: NSObject, UIImagePickerControllerDelegate, UINavigationControllerDelegate {
        let fine: (UIImage?) -> Void
        init(fine: @escaping (UIImage?) -> Void) { self.fine = fine }

        func imagePickerController(_ picker: UIImagePickerController,
                                   didFinishPickingMediaWithInfo info: [UIImagePickerController.InfoKey: Any]) {
            fine(info[.originalImage] as? UIImage)
        }

        func imagePickerControllerDidCancel(_ picker: UIImagePickerController) {
            fine(nil)
        }
    }
}


/// Voto 1–5 a cerchi grandi. Tocca di nuovo lo stesso numero per togliere il voto.
/// Pulsanti a stile semplice con area di tocco esplicita: il voto deve rispondere al primo tocco.
struct VotoSosta: View {
    @Binding var voto: Int?

    var body: some View {
        HStack(spacing: 0) {
            ForEach(1...5, id: \.self) { n in
                let acceso = (voto ?? 0) >= n
                Button {
                    withAnimation(.spring(response: 0.25, dampingFraction: 0.6)) {
                        voto = voto == n ? nil : n
                    }
                    UISelectionFeedbackGenerator().selectionChanged()
                } label: {
                    Text("\(n)")
                        .font(Rubik.black.size(22))
                        .foregroundStyle(Palette.inchiostro)
                        .frame(width: 54, height: 54)
                        .background(Circle().fill(acceso ? Palette.senape : .white))
                        .overlay(Circle().strokeBorder(Palette.inchiostro, lineWidth: acceso ? 3 : 2))
                        .scaleEffect(voto == n ? 1.1 : 1)
                        .frame(maxWidth: .infinity, minHeight: 60)
                        .contentShape(Rectangle())
                }
                .buttonStyle(.plain)
                .accessibilityLabel("Voto \(n) su 5")
                .accessibilityAddTraits(voto == n ? .isSelected : [])
            }
        }
    }
}
