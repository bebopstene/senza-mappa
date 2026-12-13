import Foundation
import Network
import SwiftUI
import UserNotifications

/// Rete sì o no: senza rete niente mappa né indizio, e niente penalità.
@MainActor
final class Rete: ObservableObject {
    @Published private(set) var online = true
    private let monitor = NWPathMonitor()

    init() {
        monitor.pathUpdateHandler = { [weak self] path in
            let ok = path.status == .satisfied
            Task { @MainActor in
                // pubblica solo i cambi veri: ogni aggiornamento ridisegnava le schermate che ascoltano la rete
                if self?.online != ok { self?.online = ok }
            }
        }
        monitor.start(queue: DispatchQueue(label: "rete"))
    }
}

/// Premium finto, per provare le funzioni a pagamento prima di StoreKit.
/// Si accende dal foglio premium ("Prova premium").
enum Premium {
    static let chiave = "premiumProva"
}

/// Promemoria e checkpoint automatici via notifica locale. Niente posizione in sottofondo:
/// la notifica vibra e la posizione si legge solo quando la tocchi.
enum Promemoria {
    static let idPromemoria = "promemoria-checkpoint"
    static let idAutomatico = "checkpoint-automatico"
    static let categoriaAuto = "CHECKPOINT_AUTO"

    static func chiediPermesso() async -> Bool {
        let c = UNUserNotificationCenter.current()
        let impostazioni = await c.notificationSettings()
        if impostazioni.authorizationStatus == .authorized { return true }
        return (try? await c.requestAuthorization(options: [.alert, .sound, .badge])) ?? false
    }

    /// Programma la notifica ripetuta per il giro in corso, in base al modo scelto.
    static func programma(per c: Camminata) async {
        ferma()
        guard c.aperta, c.modoCheckpoint != "mano" else { return }
        guard await chiediPermesso() else { return }
        let auto = c.modoCheckpoint == "automatici"
        let contenuto = UNMutableNotificationContent()
        contenuto.title = "Senza Mappa"
        contenuto.body = auto
            ? "Checkpoint automatico. Tocca per segnarlo."
            : "Sono passati \(c.promemoriaMinuti)'. Segna un checkpoint."
        contenuto.sound = .default
        contenuto.categoryIdentifier = auto ? categoriaAuto : ""
        contenuto.userInfo = ["camminata": c.id.uuidString]
        let secondi = TimeInterval(max(1, c.promemoriaMinuti) * 60)
        let trigger = UNTimeIntervalNotificationTrigger(timeInterval: secondi, repeats: true)
        let richiesta = UNNotificationRequest(identifier: auto ? idAutomatico : idPromemoria,
                                              content: contenuto, trigger: trigger)
        try? await UNUserNotificationCenter.current().add(richiesta)
    }

    static func ferma() {
        UNUserNotificationCenter.current().removePendingNotificationRequests(withIdentifiers: [idPromemoria, idAutomatico])
        UNUserNotificationCenter.current().removeDeliveredNotifications(withIdentifiers: [idPromemoria, idAutomatico])
    }

    /// Prossimo automatico previsto, per lo stato "Auto · prossimo alle 21:24".
    static func prossimo() async -> Date? {
        let pending = await UNUserNotificationCenter.current().pendingNotificationRequests()
        let trigger = pending.first { $0.identifier == idAutomatico || $0.identifier == idPromemoria }?.trigger
        return (trigger as? UNTimeIntervalNotificationTrigger)?.nextTriggerDate()
    }
}

/// Riceve il tocco sulle notifiche: un automatico toccato salva un checkpoint appena si apre la camminata.
@MainActor
final class Notifiche: NSObject, ObservableObject, UNUserNotificationCenterDelegate {
    /// Camminata da aprire perché è stata toccata una notifica.
    @Published var apri: UUID?
    /// true se la notifica toccata era un checkpoint automatico da segnare.
    @Published var segnaAutomatico = false
    /// Ultimo automatico arrivato (per "ultimo alle 21:14").
    @Published var ultimoAutomatico: Date?

    override init() {
        super.init()
        UNUserNotificationCenter.current().delegate = self
    }

    nonisolated func userNotificationCenter(_ center: UNUserNotificationCenter,
                                            didReceive response: UNNotificationResponse) async {
        let info = response.notification.request.content.userInfo
        let id = (info["camminata"] as? String).flatMap(UUID.init(uuidString:))
        let auto = response.notification.request.identifier == Promemoria.idAutomatico
        await MainActor.run {
            self.apri = id
            if auto {
                self.segnaAutomatico = true
                self.ultimoAutomatico = .now
            }
        }
    }

    /// Con l'app aperta la notifica si vede lo stesso (banner + vibrazione).
    nonisolated func userNotificationCenter(_ center: UNUserNotificationCenter,
                                            willPresent notification: UNNotification) async -> UNNotificationPresentationOptions {
        [.banner, .sound]
    }
}
