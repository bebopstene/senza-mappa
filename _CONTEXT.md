# Senza Mappa — stato e contesto

Ogni thread parte da qui e lo aggiorna a fine sessione. Regole e stack: `CLAUDE.md`. Requisiti v1: `docs/PRD.md`.

## Stato attuale (11/12/2026)
- Fase in corso: **codice della v2 come app iPhone nativa in SwiftUI** (cartella `ios-v2/`, istruzioni in `ios-v2/README.md`). Fatti Onboarding e Flusso Avvio; la camminata è una schermata provvisoria.
- Prossimo passo: Stefano la prova sul suo iPhone dal Mac (Xcode, ▶︎), poi TestFlight se ha l'Apple Developer Program.
- v1 (PWA + app iOS privata con Capacitor) completa e invariata: ultimi rilasci Live Activity, comandi Siri, import/export camminate.
- Si progetta la **v2**: app nativa pubblica su App Store, nuova versione e non aggiornamento della v1. **Stack scelto da Stefano l'11/12: SwiftUI nativo** (non più base Capacitor). Bundle ID `it.senzamappa.v2`, iOS 17+, SwiftData, nessuna dipendenza.

## Decisioni v2 (04/12/2026)
- Freemium. Free: camminate "spot" illimitate, salvano immagine e percorso, senza team. Premium: fog of war totale (Italia/mondo), team persistenti, più team tra account, badge e achievement, statistiche. Prezzo da definire (idea ~2 $/mese).
- Niente export a pagamento (GPX/PDF/immagine).
- Checkpoint manuali e automatici a intervallo scelto dall'utente (solo se abilitati, con permesso posizione).
- Il **pitstop** sostituisce il bangla: categoria cibo/drink (pub, minimarket, supermercato, altro) e una o più foto, esportabili come selfie con watermark. Niente contatori di quantità né punti sul consumo (linea guida Apple 1.4.3). Store: esplorare la città a piedi, 18+.
- Team e classifiche richiedono backend con login (Supabase, Sign in with Apple, cancellazione account in app).

## Decisioni di Stefano sulla review (07/12/2026)
- Niente pausa: il timer corre sempre.
- Checkpoint: free a mano o promemoria a intervallo (notifica che vibra). Premium: automatici via notifica da toccare, oppure permesso posizione "Sempre" detto chiaro come solo premium.
- "Con chi vai?" sostituisce spot/squadra: solo io o fino a 3 gratis, dalla 4ª persona premium.
- Percorso: partenza, tappe intermedie facoltative, arrivo (anche "lo decidiamo strada facendo").
- Sfida tra squadre: si disegna ma non è core per ora. Premium; backend da decidere.
- Arrivo obbligatorio (Stefano ha tolto "lo decidiamo strada facendo"). Tappe intermedie facoltative.
- Passante: 0 punti. Promemoria modificabile dal menu a metà giro.
- Regola dei 200 m anche per gli automatici. Default premium: notifica.
- Sosta: categorie fisse + "Altro"; voto e foto facoltativi.
- Mappa "Mi sono perso": penalità fissa per ora; "Sono in difficoltà" lascia il giro aperto.
- Indizio AI: premium; dopo 3 indizi si passa alla mappa col suo malus.
- Chiusura: si tiene premuto 3 s. Il link mostra le foto di default.
- Fog of war totale: premium. Prezzo e prova gratis: più avanti.

## Lavoro fatto
- 04/12: wireframe dei flussi v2 su Claude Design (bianco e nero, un artboard per flusso, griglia e spaziature curate): https://claude.ai/artifact/TQYfZNAuHyx8Ngccwxxtud — versione preferita da Stefano.
- 04/12: prima bozza HTML in bianco e nero dei flussi v2 (avvio, camminata alla cieca, checkpoint, pitstop, Mi sono perso, chiusura e rivelazione, mappa free/premium). Artifact privato: https://claude.ai/artifact/PFPnfQJBy6cSvFFf9Jrnr9 — copia in project files `wireframe/flussi.html`.

- 04/12 (commenti di Stefano sul canvas): aggiunto lo schermo "Partenza e arrivo" nell'Avvio e l'idea v2 "Indizio AI" (artboard 5b): indizi solo a parole tra il passante e la mappa, −5 contro −15, massimo 3 indizi. Modifiche di Stefano sul canvas: squadra premium oltre 3 persone, checkpoint automatici premium.
- 04/12: review UX con 24 profili simulati (17 free, 7 premium) sui wireframe: 0 completati senza fatica, 19 con fatica, 5 abbandoni. Doc: https://claude.ai/artifact/3X6bqounb7hYfEKoP1uP22. P0: pitstop in un solo foglio; togliere spot/squadra ("Con chi?", 3 gratis); stati per permesso negato/GPS/offline; chiusura con conferma e riapri 10 s; foglio premium/paywall; riprendi camminata.

- 07/12: canvas aggiornato con i P0 e i P1 della review e le decisioni sopra (versione 46): avvio su due righe con stati (posizione negata, foglio premium, riprendi, profilo); Annulla 5 s dopo ogni punto; timbro "+2" o "troppo vicino"; GPS incerto con "Salva e riprova dopo"; sosta in un foglio con categorie aperte; "Sono in difficoltà" e offline in Mi sono perso; chiusura tenendo premuto + "Siete arrivati?" + Riapri 10 s; nuova tavola 8 "Sfida tra squadre (non core)". Poi Stefano ha risposto sulle tavole ai "Da decidere": diventati riquadri "Deciso" (versione 50).

- 07/12: concept visivo v2 (Stefano vuole massimalismo, personaggi, colori super accesi; riferimenti: board Pinterest con Klubi, Suntera, Aptivo, The Townies, tarocchi, avatar con caschi). Doc: https://claude.ai/artifact/1Yb6f2fbPyjv9Nturb3Add — tavole su Claude Design: https://claude.ai/artifact/1wg7jE59vfncmnQfshXfpy. Tre direzioni: A "Arcani di strada" (consigliata: un colore pieno per momento, squadra = banda di 8 arcani-avatar, ogni giro chiuso diventa una carta dei tarocchi da condividere), B "Pop di quartiere" (blob morbidi, angoli grandi), C "Brutal fluo" (v1 con colori fluo, costo minimo). Palette proposta: limone #FFE600, acido #B8F23A, cielo #7FD6FF, rosa #FF7AD9, arancio #FF7A1A, pomodoro #FF3B2F (inchiostro nero); viola #5B2EFF, bosco #1E5B3A (inchiostro crema #FFF4E0). Font: Bricolage Grotesque (titoli e testo) + Space Mono (numeri). Stefano ha scelto la direzione A "Arcani di strada" (07/12) e la v2 rompe con il cemento della v1 (niente ombre piene né angoli a zero). Cane randagio come mascotte: "potrebbe essere, capiamo". Midjourney o illustratore e carta fissa o pescata: ci pensa.
- 07/12: 5 schermate chiave in stile A (partenza, camminata, pitstop, mi sono perso, carta del giro) nella pagina "Schermate A" delle tavole su Claude Design; prompt Midjourney per gli 8 arcani nel doc del concept. Personaggi abbozzati in SVG, da sostituire con le illustrazioni vere. Poi, su richiesta di Stefano ("il concept tiene se tutto è più rotondo e morbido"), tutto arrotondato: pulsanti a pillola, card 28–32 px, niente ombre piene, font unico Rubik (Space Mono e Archivo Black escono).
- 07/12: Stefano ha mandato una nuova moodboard (8 immagini, copiate in project files `moodboard/`): carta crema con grana, card e pulsanti molto tondi, personaggi-blob con occhi grandi tipo Suntera, adesivi con bordo bianco, stelle/starburst, carte collezionabili stile trading card, titoli enormi tondi e maiuscoli. Ridisegnato il flusso 1 Avvio in 7 schermate (regole, home, con chi vai, percorso, checkpoint, posizione, partiti) nella pagina "Flusso Avvio" delle tavole. Palette di questa versione, più calda: corallo #FF6B57, lilla #B79CF2, senape #E0B422, rosa #F78FB3, acido #C6F432 (testo nero); blu #2F4FE0, verde #1A6B3C (testo crema #F4ECDD). Stefano: "ottimo inizio, teniamolo buono" — è la base visiva di riferimento per i prossimi flussi; lui intanto esplora altri tool.
- 11/12: aggiunto il flusso Onboarding nello stesso stile (pagina "Onboarding" delle tavole): benvenuto, 3 slide (niente mappa, segna i punti, scopri il giro), login con Apple, Google o mail e spunta 18+. Il doppione "Come si gioca" nel flusso Avvio l'ha sistemato Stefano a mano sulle tavole.

- 11/12: avviata l'app v2 in **SwiftUI** (`ios-v2/`). Stefano ha scelto SwiftUI nativo contro la raccomandazione React + Capacitor. Progetto Xcode scritto a mano (cartella sincronizzata, Xcode 16+), mai compilato qui (niente Mac nel cloud): il primo build sul Mac potrebbe chiedere piccole correzioni. Dentro: tema (palette calda, Rubik statico incluso, pillole, grana), personaggi-blob disegnati in codice dagli SVG delle tavole, Onboarding (benvenuto, 3 slide con swipe, login di prova con spunta 18+ obbligatoria), Avvio (home con giro aperto e ultime camminate, con chi vai con 3 amici gratis, percorso con arrivo obbligatorio, checkpoint a mano/promemoria e automatici premium, permesso posizione con stato negato, Partiti! che salva il punto 0 prima di mostrarsi), camminata provvisoria (checkpoint a mano, chiusura tenendo premuto 3 s). Icona provvisoria: il Viandante bendato su senape.

## Domande aperte (app v2, 11/12)
- Login vero (Sign in with Apple, Google, mail): serve il backend (Supabase) e l'Apple Developer Program.
- Flusso camminata, sosta, Mi sono perso e chiusura: da disegnare prima di codificarli.
- Amici gratis: il codice ne permette 3 oltre a chi usa l'app ("2 su 3 gratis" come nelle tavole); da confermare se "3" conta anche te.

## Domande aperte (dal concept visivo, 07/12)
- Mascotte/narratore: il cane randagio o la banda intera?
- Illustrazioni: Midjourney, illustratore o mix?
- Carta del giro: arcano fisso o pescato a caso tra la squadra?

## Domande aperte (dai wireframe)
- Prezzo del premium e prova gratis.
- Backend per sfida e squadre tra account.
- Il passante resta in v2 o diventa un tipo di checkpoint?
- Mappa nella nebbia durante la camminata: free? Fog of war totale = premium?
- Nel wireframe: premiazione solo premium, punteggio anche nel free. Da confermare.
