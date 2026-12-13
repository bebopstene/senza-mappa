import CoreLocation
import Foundation

/// Legge la posizione solo quando serve (al tap o al rientro nell'app): niente tracciamento continuo.
/// Ogni lettura ascolta il GPS per al massimo `maxSecondi` e tiene la più precisa.
@MainActor
final class Posizione: NSObject, ObservableObject, CLLocationManagerDelegate {
    @Published private(set) var stato: CLAuthorizationStatus
    /// true mentre una lettura è in corso ("Cerco la posizione…").
    @Published private(set) var cerco = false

    private let manager: CLLocationManager
    private var attesaPermesso: CheckedContinuation<CLAuthorizationStatus, Never>?
    private var attesaLettura: CheckedContinuation<CLLocation?, Never>?
    private var migliore: CLLocation?
    private var lettura = 0
    private let buonaAbbastanza: Double = 15

    override init() {
        let m = CLLocationManager()
        manager = m
        stato = m.authorizationStatus
        super.init()
        manager.delegate = self
        manager.desiredAccuracy = kCLLocationAccuracyBest
        manager.activityType = .fitness
    }

    var autorizzata: Bool { stato == .authorizedWhenInUse || stato == .authorizedAlways }
    var negata: Bool { stato == .denied || stato == .restricted }

    /// Chiede il permesso "mentre usi l'app". Torna subito se è già deciso.
    func chiediPermesso() async -> CLAuthorizationStatus {
        guard stato == .notDetermined else { return stato }
        return await withCheckedContinuation { cont in
            attesaPermesso = cont
            manager.requestWhenInUseAuthorization()
        }
    }

    /// Una lettura: ascolta per al massimo `maxSecondi`, si ferma prima se arriva una lettura entro 15 m.
    /// nil se il permesso manca o non arriva niente.
    func leggi(maxSecondi: Double = 10) async -> CLLocation? {
        guard autorizzata else { return nil }
        annulla()
        migliore = nil
        cerco = true
        lettura += 1
        let questa = lettura
        return await withCheckedContinuation { cont in
            attesaLettura = cont
            manager.startUpdatingLocation()
            Task { @MainActor [weak self] in
                try? await Task.sleep(for: .seconds(maxSecondi))
                guard let self, self.lettura == questa else { return }
                self.chiudi(con: self.migliore)
            }
        }
    }

    /// Lettura breve per il punto di partenza.
    func leggiUnaVolta() async -> CLLocation? { await leggi(maxSecondi: 8) }

    /// Interrompe la lettura in corso (tasto "Annulla" di "Cerco la posizione…").
    func annulla() {
        chiudi(con: nil)
    }

    private func chiudi(con loc: CLLocation?) {
        manager.stopUpdatingLocation()
        cerco = false
        if let cont = attesaLettura {
            attesaLettura = nil
            cont.resume(returning: loc)
        }
    }

    nonisolated func locationManagerDidChangeAuthorization(_ manager: CLLocationManager) {
        let nuovo = manager.authorizationStatus
        Task { @MainActor in
            self.stato = nuovo
            if nuovo != .notDetermined, let cont = self.attesaPermesso {
                self.attesaPermesso = nil
                cont.resume(returning: nuovo)
            }
        }
    }

    nonisolated func locationManager(_ manager: CLLocationManager, didUpdateLocations locations: [CLLocation]) {
        let nuove = locations
        Task { @MainActor in
            guard self.attesaLettura != nil else { return }
            for l in nuove where l.horizontalAccuracy >= 0 {
                // scarta letture vecchie rimaste in cache
                guard abs(l.timestamp.timeIntervalSinceNow) < 15 else { continue }
                if let m = self.migliore, m.horizontalAccuracy <= l.horizontalAccuracy { continue }
                self.migliore = l
            }
            if let m = self.migliore, m.horizontalAccuracy <= self.buonaAbbastanza {
                self.chiudi(con: m)
            }
        }
    }

    nonisolated func locationManager(_ manager: CLLocationManager, didFailWithError error: Error) {
        // locationUnknown è temporaneo: si continua ad ascoltare fino allo scadere.
        if (error as? CLError)?.code == .locationUnknown { return }
        Task { @MainActor in self.chiudi(con: self.migliore) }
    }
}
