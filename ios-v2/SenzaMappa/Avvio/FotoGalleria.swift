import SwiftData
import SwiftUI
import UIKit

/// Tutte le foto delle soste, dalla più recente. Ogni foto si condivide con il watermark di Senza Mappa.
struct FotoSheet: View {
    @Query(filter: #Predicate<Punto> { $0.tipo == "sosta" }, sort: \Punto.quando, order: .reverse)
    private var soste: [Punto]
    @Environment(\.dismiss) private var dismiss
    @State private var aperta: Punto?

    private var conFoto: [Punto] { soste.filter { $0.foto != nil } }

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 14) {
                HStack {
                    Occhiello("Foto")
                    Spacer()
                    Button("Chiudi") { dismiss() }.buttonStyle(TextLinkStyle())
                }
                Titolo("Le vostre\nsoste", size: 50)
                if conFoto.isEmpty {
                    Paragrafo("Ancora nessuna foto. Alla prossima sosta tocca \"Scatta\": resta qui, col bollo di Senza Mappa.",
                              size: 17)
                } else {
                    Paragrafo("\(conFoto.count) foto. Tocca per condividerla.", size: 17)
                    LazyVGrid(columns: Array(repeating: GridItem(.flexible(), spacing: 8), count: 3), spacing: 8) {
                        ForEach(conFoto) { p in
                            Button { aperta = p } label: { Miniatura(punto: p) }
                                .buttonStyle(.plain)
                        }
                    }
                }
            }
            .padding(22)
        }
        .foregroundStyle(Palette.inchiostro)
        .background(Palette.corallo.ignoresSafeArea())
        .presentationCornerRadius(32)
        .sheet(item: $aperta) { p in FotoDettaglio(punto: p) }
    }
}

/// Miniatura quadrata, ridotta in sottofondo una volta sola (niente scatti nello scorrere).
struct Miniatura: View {
    let punto: Punto
    @State private var img: UIImage?

    var body: some View {
        Color.white.opacity(0.4)
            .aspectRatio(1, contentMode: .fit)
            .overlay {
                if let img { Image(uiImage: img).resizable().scaledToFill() }
            }
            .clipShape(RoundedRectangle(cornerRadius: 18))
            .overlay(RoundedRectangle(cornerRadius: 18).strokeBorder(Palette.inchiostro, lineWidth: 2))
            .task(id: punto.id) {
                guard img == nil, let dati = punto.foto else { return }
                img = await Task.detached(priority: .utility) {
                    UIImage(data: dati)?.preparingThumbnail(of: CGSize(width: 360, height: 360))
                }.value
            }
            .accessibilityLabel(punto.nomePosto ?? "Foto della sosta")
    }
}

/// Foto grande con il watermark, pronta da condividere.
struct FotoDettaglio: View {
    let punto: Punto
    @Environment(\.dismiss) private var dismiss
    @State private var marchiata: UIImage?

    var body: some View {
        VStack(spacing: 16) {
            HStack {
                Occhiello(punto.nomePosto ?? punto.categoria ?? "Sosta")
                Spacer()
                Button("Chiudi") { dismiss() }.buttonStyle(TextLinkStyle())
            }
            if let marchiata {
                Image(uiImage: marchiata)
                    .resizable().scaledToFit()
                    .clipShape(RoundedRectangle(cornerRadius: 24))
                    .frame(maxHeight: .infinity)
                ShareLink(item: Image(uiImage: marchiata),
                          preview: SharePreview(punto.nomePosto ?? "Senza Mappa", image: Image(uiImage: marchiata))) {
                    Text("Condividi")
                        .font(Rubik.extrabold.size(22))
                        .textCase(.uppercase)
                        .frame(maxWidth: .infinity).frame(height: 68)
                        .background(Capsule().fill(Palette.inchiostro))
                        .foregroundStyle(Palette.crema)
                }
                Paragrafo("Instagram, WhatsApp, dove vuoi. Il bollo resta sulla foto.", size: 15, align: .center)
            } else {
                Spacer()
                ProgressView().tint(Palette.inchiostro)
                Spacer()
            }
        }
        .padding(22)
        .foregroundStyle(Palette.inchiostro)
        .background(Palette.crema.ignoresSafeArea())
        .presentationCornerRadius(32)
        .task {
            guard let dati = punto.foto else { return }
            let foto = await Task.detached(priority: .userInitiated) { UIImage(data: dati) }.value
            guard let foto else { return }
            marchiata = Watermark.applica(a: foto, posto: punto.nomePosto, quando: punto.quando)
        }
    }
}

/// Il bollo di Senza Mappa sopra la foto: adesivo col nome, il posto e la data, e il Viandante bendato.
enum Watermark {
    @MainActor
    static func applica(a foto: UIImage, posto: String?, quando: Date) -> UIImage? {
        let larghezza: CGFloat = 1080
        let altezza = larghezza * foto.size.height / max(foto.size.width, 1)
        let vista = FotoMarchiata(foto: foto, posto: posto, quando: quando)
            .frame(width: larghezza, height: altezza)
        let r = ImageRenderer(content: vista)
        r.scale = 1
        return r.uiImage
    }
}

private struct FotoMarchiata: View {
    let foto: UIImage
    let posto: String?
    let quando: Date

    var body: some View {
        Image(uiImage: foto)
            .resizable()
            .scaledToFill()
            .overlay(alignment: .bottomLeading) {
                VStack(alignment: .leading, spacing: 10) {
                    Text("SENZA MAPPA")
                        .font(Rubik.black.size(54))
                        .foregroundStyle(Palette.inchiostro)
                        .padding(.horizontal, 34).padding(.vertical, 16)
                        .background(Capsule().fill(Palette.acido))
                        .overlay(Capsule().strokeBorder(.white, lineWidth: 10).padding(-10))
                        .rotationEffect(.degrees(-5))
                    Text([posto, quando.formatted(.dateTime.day().month(.abbreviated).year())]
                            .compactMap { $0 }.joined(separator: " · "))
                        .font(Rubik.bold.size(32))
                        .foregroundStyle(Palette.crema)
                        .padding(.horizontal, 22).padding(.vertical, 10)
                        .background(Capsule().fill(Palette.inchiostro))
                }
                .padding(48)
            }
            .overlay(alignment: .topTrailing) {
                Arcano.viandante(occhi: .benda, bocca: .sorriso, corpo: Palette.senape)
                    .frame(width: 190)
                    .rotationEffect(.degrees(8))
                    .padding(40)
            }
            .clipped()
    }
}
