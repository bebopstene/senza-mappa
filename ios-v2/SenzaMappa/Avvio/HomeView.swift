import SwiftData
import SwiftUI
import UIKit

struct HomeView: View {
    var nuovoGiro: () -> Void
    var riprendi: (UUID) -> Void

    @Query(sort: \Camminata.iniziata, order: .reverse) private var camminate: [Camminata]
    @State private var profilo = false
    @State private var presto: Presto?

    private var aperta: Camminata? { camminate.first(where: \.aperta) }
    private var chiuse: [Camminata] { Array(camminate.filter { !$0.aperta }.prefix(2)) }

    var body: some View {
        Screen(bg: Palette.lilla, spacing: 14) {
            HStack {
                Titolo("Senza\nMappa", size: 30)
                Button { profilo = true } label: {
                    Arcano(corpo: Palette.rosa, cappello: .cappuccio, occhi: .mezzaluna, bocca: .ghigno, adesivo: false)
                        .frame(width: 44, height: 38)
                        .frame(width: 52, height: 52)
                        .background(Circle().fill(Palette.inchiostro))
                }
                .accessibilityLabel("Profilo")
            }

            if let aperta {
                Button { riprendi(aperta.id) } label: {
                    HStack {
                        Text("Giro aperto da \(minutiDa(aperta.iniziata))")
                        Spacer()
                        Text("Riprendi").font(Rubik.black.size(17))
                    }
                }
                .buttonStyle(PillStyle(fill: Palette.senape, fullWidth: true))
            }

            ZStack(alignment: .topLeading) {
                Arcano.viandante()
                    .frame(width: 250)
                    .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .bottom)
                Stella(text: "Niente\nmappe", fill: Palette.acido, size: 104, angle: -12)
                    .offset(x: -10)
            }
            .frame(height: aperta == nil ? 250 : 200)

            Button("Parti", action: nuovoGiro)
                .buttonStyle(BigButtonStyle(height: 76, fontSize: 30))

            if !chiuse.isEmpty {
                Occhiello("Ultime camminate")
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .padding(.top, 4)
                ForEach(chiuse) { c in
                    Biglietto(sinistra: c.nome, destra: c.iniziata.formatted(.dateTime.day().month(.abbreviated)), buchi: Palette.lilla)
                }
            } else {
                Paragrafo("Il primo giro è il più difficile. Poi diventa un vizio.", size: 16, align: .center)
                    .padding(.top, 4)
            }

            Spacer(minLength: 0)
            HStack(spacing: 8) {
                Button("I posti") { presto = Presto(nome: "I posti") }
                    .buttonStyle(PillStyle(fullWidth: true))
                Button("Archivio") { presto = Presto(nome: "Archivio") }
                    .buttonStyle(PillStyle(fullWidth: true))
                Button("Premium") { presto = Presto(nome: "Premium") }
                    .buttonStyle(PillStyle(fill: Palette.rosa, fullWidth: true))
            }
        }
        .sheet(isPresented: $profilo) { ProfiloSheet() }
        .sheet(item: $presto) { p in
            PrestoSheet(nome: p.nome)
        }
    }

    private func minutiDa(_ d: Date) -> String {
        let m = Int(Date.now.timeIntervalSince(d) / 60)
        return m < 60 ? "\(m)'" : "\(m / 60)h \(m % 60)'"
    }
}

struct Presto: Identifiable {
    let nome: String
    var id: String { nome }
}

/// Card a biglietto con i due buchi laterali (Ultime camminate).
struct Biglietto: View {
    let sinistra: String
    let destra: String
    var buchi: Color

    var body: some View {
        HStack {
            Text(sinistra).font(Rubik.bold.size(17))
            Spacer()
            Text(destra).font(Rubik.extrabold.size(17))
        }
        .padding(.vertical, 14)
        .padding(.horizontal, 18)
        .background(RoundedRectangle(cornerRadius: 22).fill(Palette.crema))
        .overlay(alignment: .leading) { Circle().fill(buchi).frame(width: 18).offset(x: -9) }
        .overlay(alignment: .trailing) { Circle().fill(buchi).frame(width: 18).offset(x: 9) }
    }
}

struct PrestoSheet: View {
    let nome: String
    @Environment(\.dismiss) private var dismiss

    var body: some View {
        Screen(bg: Palette.senape, grain: true) {
            Spacer()
            Arcano.passante(corpo: Palette.corallo).frame(width: 160)
            Titolo("\(nome)\narriva presto", size: 40, align: .center)
            Paragrafo("Questa parte non è ancora costruita. Intanto, cammina.", size: 18, align: .center)
            Spacer()
            Button("Ok") { dismiss() }
                .buttonStyle(BigButtonStyle())
        }
        .presentationDetents([.medium])
        .presentationCornerRadius(32)
    }
}

struct ProfiloSheet: View {
    @AppStorage("onboardingFatto") private var onboardingFatto = true
    @AppStorage("accesso") private var accesso = ""
    @Environment(\.dismiss) private var dismiss

    var body: some View {
        Screen(bg: Palette.crema, grain: true) {
            Occhiello("Profilo").padding(.top, 12)
            Titolo("Ciao,\nviandante", size: 44, align: .center)
            Paragrafo(accesso.isEmpty ? "Non hai fatto l'accesso." : "Accesso con \(accesso) (di prova, solo su questo telefono).",
                      size: 17, align: .center)
            Spacer()
            Button("Esci e rifai l'onboarding") {
                accesso = ""
                onboardingFatto = false
                dismiss()
            }
            .buttonStyle(BigButtonStyle(fill: .clear, ink: Palette.inchiostro, fontSize: 18, uppercase: false, outline: Palette.inchiostro))
            Button("Chiudi") { dismiss() }
                .buttonStyle(BigButtonStyle())
        }
        .presentationDetents([.medium])
        .presentationCornerRadius(32)
    }
}
