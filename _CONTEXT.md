# Senza Mappa — stato e contesto

Ogni thread parte da qui e lo aggiorna a fine sessione. Regole e stack: `CLAUDE.md`. Requisiti v1: `docs/PRD.md`.

## Stato attuale (04/12/2026)
- v1 (PWA + app iOS privata con Capacitor) completa e invariata: ultimi rilasci Live Activity, comandi Siri, import/export camminate.
- Si progetta la **v2**: app nativa pubblica su App Store (base Capacitor), nuova versione e non aggiornamento della v1.

## Decisioni v2 (04/12/2026)
- Freemium. Free: camminate "spot" illimitate, salvano immagine e percorso, senza team. Premium: fog of war totale (Italia/mondo), team persistenti, più team tra account, badge e achievement, statistiche. Prezzo da definire (idea ~2 $/mese).
- Niente export a pagamento (GPX/PDF/immagine).
- Checkpoint manuali e automatici a intervallo scelto dall'utente (solo se abilitati, con permesso posizione).
- Il **pitstop** sostituisce il bangla: categoria cibo/drink (pub, minimarket, supermercato, altro) e una o più foto, esportabili come selfie con watermark. Niente contatori di quantità né punti sul consumo (linea guida Apple 1.4.3). Store: esplorare la città a piedi, 18+.
- Team e classifiche richiedono backend con login (Supabase, Sign in with Apple, cancellazione account in app).

## Lavoro fatto
- 04/12: wireframe dei flussi v2 su Claude Design (bianco e nero, un artboard per flusso, griglia e spaziature curate): https://claude.ai/artifact/TQYfZNAuHyx8Ngccwxxtud — versione preferita da Stefano.
- 04/12: prima bozza HTML in bianco e nero dei flussi v2 (avvio, camminata alla cieca, checkpoint, pitstop, Mi sono perso, chiusura e rivelazione, mappa free/premium). Artifact privato: https://claude.ai/artifact/PFPnfQJBy6cSvFFf9Jrnr9 — copia in project files `wireframe/flussi.html`.

- 04/12 (commenti di Stefano sul canvas): aggiunto lo schermo "Partenza e arrivo" nell'Avvio e l'idea v2 "Indizio AI" (artboard 5b): indizi solo a parole tra il passante e la mappa, −5 contro −15, massimo 3 indizi. Modifiche di Stefano sul canvas: squadra premium oltre 3 persone, checkpoint automatici premium.
- 04/12: review UX con 24 profili simulati (17 free, 7 premium) sui wireframe: 0 completati senza fatica, 19 con fatica, 5 abbandoni. Doc: https://claude.ai/artifact/3X6bqounb7hYfEKoP1uP22. P0: pitstop in un solo foglio; togliere spot/squadra ("Con chi?", 3 gratis); stati per permesso negato/GPS/offline; chiusura con conferma e riapri 10 s; foglio premium/paywall; riprendi camminata.

## Domande aperte (dai wireframe)
- Checkpoint automatici con telefono in tasca: oggi non partono. Notifica che apre l'app, oppure permesso "Sempre" solo premium (in tensione con "niente tracciamento continuo")?
- Sfida tra squadre premium: disegnarla o toglierla dalla promessa?
- Arrivo scelto all'avvio: obbligatorio? L'app avvisa all'arrivo?
- Indizio AI: free o premium (costo per uso)? Verso cosa punta senza arrivo? Offline?
- Spot/squadra: schermo a sé o interruttore in home?
- Il passante resta in v2 o diventa un tipo di checkpoint?
- Mappa nella nebbia durante la camminata: free? Fog of war totale = premium?
- Pitstop: quattro passi (nome, categoria, foto, voto) sono troppi? Foto subito o a fine giro?
- Nel free la premiazione si salta? Il punteggio resta nel free o va solo nel premium con badge?
