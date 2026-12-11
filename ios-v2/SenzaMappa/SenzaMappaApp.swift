import SwiftData
import SwiftUI

@main
struct SenzaMappaApp: App {
    @StateObject private var posizione = Posizione()

    var body: some Scene {
        WindowGroup {
            RootView()
                .environmentObject(posizione)
        }
        .modelContainer(for: [Camminata.self, Punto.self])
    }
}

/// Smista tra onboarding, home, nuovo giro e camminata in corso.
struct RootView: View {
    @AppStorage("onboardingFatto") private var onboardingFatto = false
    @State private var schermo: Schermo = .home

    enum Schermo: Equatable {
        case home
        case nuovoGiro
        case camminata(UUID)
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
                        riprendi: { vai(.camminata($0)) }
                    )
                    .transition(.move(edge: .leading))
                case .nuovoGiro:
                    NuovoGiroFlow(
                        annulla: { vai(.home) },
                        partiti: { vai(.camminata($0)) }
                    )
                    .transition(.move(edge: .trailing))
                case .camminata(let id):
                    CamminataView(id: id, esci: { vai(.home) })
                        .transition(.move(edge: .trailing))
                }
            }
        }
        .statusBarHidden(false)
    }

    private func vai(_ s: Schermo) {
        withAnimation(.spring(response: 0.4, dampingFraction: 0.9)) { schermo = s }
    }
}
