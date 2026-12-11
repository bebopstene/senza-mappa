import CoreLocation
import Foundation

/// Legge la posizione una volta sola, quando serve (niente tracciamento continuo).
@MainActor
final class Posizione: NSObject, ObservableObject, CLLocationManagerDelegate {
    @Published private(set) var stato: CLAuthorizationStatus

    private let manager: CLLocationManager
    private var attesaPermesso: CheckedContinuation<CLAuthorizationStatus, Never>?
    private var attesaLettura: CheckedContinuation<CLLocation?, Never>?

    override init() {
        let m = CLLocationManager()
        manager = m
        stato = m.authorizationStatus
        super.init()
        manager.delegate = self
        manager.desiredAccuracy = kCLLocationAccuracyBest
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

    /// Una lettura singola. nil se il permesso manca o il GPS non risponde.
    func leggiUnaVolta() async -> CLLocation? {
        guard autorizzata else { return nil }
        attesaLettura?.resume(returning: nil)
        return await withCheckedContinuation { cont in
            attesaLettura = cont
            manager.requestLocation()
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
        let ultima = locations.last
        Task { @MainActor in
            self.attesaLettura?.resume(returning: ultima)
            self.attesaLettura = nil
        }
    }

    nonisolated func locationManager(_ manager: CLLocationManager, didFailWithError error: Error) {
        Task { @MainActor in
            self.attesaLettura?.resume(returning: nil)
            self.attesaLettura = nil
        }
    }
}
