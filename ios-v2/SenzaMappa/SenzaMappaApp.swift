import SwiftData
import SwiftUI

@main
struct SenzaMappaApp: App {
    @StateObject private var posizione = Posizione()
    @StateObject private var rete = Rete()
    @StateObject private var notifiche = Notifiche()

    var body: some Scene {
        WindowGroup {
            RootView()
                .environmentObject(posizione)
                .environmentObject(rete)
                .environmentObject(notifiche)
        }
        .modelContainer(for: [Camminata.self, Punto.self, Posto.self])
    }
}

/// Smista tra onboarding, home, nuovo giro e camminata in corso.
struct RootView: View {
    @AppStorage("onboardingFatto") private var onboardingFatto = false
    @State private var schermo: Schermo = .home
    @State private var riaperto = false
    @EnvironmentObject private var notifiche: Notifiche
    @Query(filter: #Predicate<Camminata> { $0.chiusa == nil }) private var aperte: [Camminata]

    enum Schermo: Equatable {
        case home
        case nuovoGiro
        case camminata(UUID)
        case rivela(UUID)
    }

    var body: some View {
        Group {
            if !onboardingFatto {
                OnboardingFlow { withAnimation(.easeInOut) { onboardingFatto = true } }
                    .transition(.opacity)
            } else {
                switch schermo {
                case .home:
                    HomeView(
                        nuovoGiro: { vai(.nuovoGiro) },
                        riprendi: { vai(.camminata($0)) },
                        apri: { vai(.rivela($0)) }
                    )
                    .transition(.move(edge: .leading))
                case .nuovoGiro:
                    NuovoGiroFlow(
                        annulla: { vai(.home) },
                        partiti: { vai(.camminata($0)) }
                    )
                    .transition(.move(edge: .trailing))
                case .camminata(let id):
                    CamminataView(id: id, esci: { vai(.home) }, rivela: { vai(.rivela($0)) })
                        .id(id)
                        .transition(.move(edge: .trailing))
                case .rivela(let id):
                    RivelaView(id: id, fine: { vai(.home) })
                        .transition(.opacity)
                }
            }
        }
        .onAppear {
            // un giro rimasto aperto si riprende subito all'apertura dell'app
            guard !riaperto, onboardingFatto, let aperta = aperte.first else { return }
            riaperto = true
            schermo = .camminata(aperta.id)
        }
        .onChange(of: notifiche.apri) { _, id in
            guard let id, onboardingFatto else { return }
            notifiche.apri = nil
            if schermo != .camminata(id) { vai(.camminata(id)) }
        }
    }

    private func vai(_ s: Schermo) {
        withAnimation(.spring(response: 0.4, dampingFraction: 0.9)) { schermo = s }
    }
}
