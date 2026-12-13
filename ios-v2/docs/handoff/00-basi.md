# 0 · Basi comuni

## Cosa c'è
- **Dati (SwiftData)** `Model/Model.swift`: `Camminata` (ora con coordinate dell'arrivo, percorso fatto e ottimale, schermo acceso, momento migliore), `Punto` (tipi: partenza, checkpoint, checkpointAuto, sosta, passante, perso, indizio, difficolta, arrivo; campi sosta: categoria, nome, voto, foto; `inSospeso`), `Posto` (ex bangla, riconosciuto entro 40 m). Migrazione leggera: i campi nuovi hanno un default.
- **Punteggio v2** `Model/Punteggio.swift`: si ricalcola sempre, non si salva. Checkpoint +2 solo a ≥ 200 m dal punto precedente con posizione, sosta +5, +3 per km, passante 0, indizio −5, mappa −15.
- **GPS** `Model/Posizione.swift`: ogni lettura ascolta al massimo N secondi e tiene la più precisa, si ferma prima sotto i 15 m. Niente tracciamento continuo: parte solo al tap o al rientro nell'app.
- **Rete** e **notifiche** `Model/Servizi.swift`: `Rete` (NWPathMonitor), `Promemoria` (notifica locale ripetuta), `Notifiche` (tocco sulla notifica → apre il giro; se era un automatico segna il checkpoint).
- **Apple Maps** `Model/Mappe.swift`: cerca l'arrivo scritto a mano, i nomi dei posti entro 60 m, il percorso a piedi tratto per tratto (dritto se un tratto fallisce). Sostituisce Overpass e `/api/route` della v1: nativo, senza chiavi.

## Decisioni prese al posto tuo
- **Punti della sosta: +5.** Nella v1 il bangla valeva 10 (+5 se nuovo). Con il pitstop e la regola Apple sul consumo ho tenuto un valore unico e più basso. Da confermare.
- **Birre: tolte del tutto** (decisione del 04/12 sui contatori di consumo). Il wireframe della chiusura mostrava ancora "Birre: 4 · 0 punti".
- **Apple Maps al posto di OpenRouteService/OSRM**: niente server, ma i percorsi a piedi di Apple sono meno precisi nei vicoli.

## Review e correzioni
- Due variabili locali con lo stesso nome della funzione che le inizializzava (`metri`, `tratto`): in Swift non compila. Rinominate.
- `Posizione.leggi` usa un contatore di letture, così il timeout di una lettura vecchia non chiude quella nuova.
