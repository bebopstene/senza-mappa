# Senza Mappa v2 — app iPhone nativa (SwiftUI)

App nuova e separata dalla v1 (che resta la PWA + Capacitor in `ios/`). Bundle ID `it.senzamappa.v2`, iOS 17+, SwiftUI + SwiftData, nessuna dipendenza esterna.

## Cosa c'è

- **Onboarding**: benvenuto, 3 slide (niente mappa, segna i punti, scopri il giro), login con spunta 18+.
- **Avvio**: home, con chi vai (fino a 3 amici gratis), percorso (partenza, tappe facoltative, arrivo obbligatorio), checkpoint (a mano o promemoria; automatici = premium), permesso posizione, "Partiti!".
- **Camminata alla cieca**: checkpoint (con regola dei 200 m, precisione, riprova e punti in sospeso), sosta (categoria, posto riconosciuto, voto, foto), passante, menu (modalità checkpoint, schermo acceso, annulla ultimo, regole, squadra), nebbia (premium).
- **Mi sono perso**: chiedi a un passante, mappa 30 s tenendo premuto (−15), indizi a regole (−5, max 3), difficoltà vera (condividi posizione, 112).
- **Chiusura**: tieni premuto 3 s, "siete arrivati?", Riapri per 10 s.
- **Rivelazione**: mappa col percorso fatto e quello ottimale, riepilogo punti, carta dei tarocchi condivisibile, premiazione del momento migliore.
- **Home**: archivio camminate, I Posti (visti e da provare), foglio premium con interruttore "Prova premium".

Da sapere:
- Il login è **di prova**: salva solo il metodo scelto sul telefono. Apple, Google e mail veri arrivano con il backend.
- Premium non si paga ancora: l'interruttore "Prova premium" sblocca tutto per i test.
- I personaggi sono gli abbozzi vettoriali delle tavole, da sostituire con le illustrazioni vere.
- Profilo (in alto a destra nella home) → "Esci e rifai l'onboarding" per riprovare il giro dall'inizio.
- Cosa è stato deciso flusso per flusso e la lista di QA: `docs/handoff/README.md`.

## Struttura

```
ios-v2/
  SenzaMappa.xcodeproj    progetto Xcode (la cartella SenzaMappa/ è sincronizzata: i file nuovi entrano da soli)
  Info.plist              solo i font; il resto è nelle impostazioni del target
  SenzaMappa/
    SenzaMappaApp.swift   ingresso e smistamento tra onboarding, home, nuovo giro, camminata
    Theme/                colori, Rubik, pulsanti a pillola, personaggi (Arcano), stelle e adesivi
    Model/                SwiftData (Camminata, Punto, Posto), punteggio, posizione, mappe, notifiche
    Onboarding/  Avvio/  Walk/  Rivela/
    Fonts/                Rubik statico (OFL)
```

Regole di prodotto da `CLAUDE.md` già rispettate: niente mappa né coordinate a schermo durante il giro, posizione letta solo al tap, ogni punto salvato su disco prima della conferma a schermo.

## Provarla sul tuo iPhone (serve il Mac)

1. Installa o aggiorna **Xcode** dal Mac App Store (versione 16 o successiva).
2. Nel terminale, dalla cartella del repo: `git pull` e poi `open ios-v2/SenzaMappa.xcodeproj`.
3. In Xcode: clic su **SenzaMappa** (icona blu in alto a sinistra) → target **SenzaMappa** → scheda **Signing & Capabilities** → **Team**: il tuo Apple ID. Lascia "Automatically manage signing" acceso. Se il Bundle Identifier risulta preso, cambialo (es. `it.senzamappa.v2.stefano`).
4. Collega l'iPhone col cavo, sbloccalo e scegli l'iPhone in alto nella barra di Xcode.
5. Premi **▶︎** (Cmd+R). La prima volta sull'iPhone: Impostazioni → Generali → VPN e gestione dispositivo → autorizza il tuo profilo sviluppatore. Su iOS 16+ serve anche la **Modalità sviluppatore** (Impostazioni → Privacy e sicurezza).

Con un Apple ID gratuito l'app scade dopo 7 giorni: basta ripremere ▶︎.

Senza iPhone: scegli un simulatore (es. iPhone 16) e premi ▶︎.

## TestFlight (serve l'Apple Developer Program, 99 €/anno)

1. Su [App Store Connect](https://appstoreconnect.apple.com) → **App** → **+** → Nuova app: piattaforma iOS, nome "Senza Mappa" (se è preso, aggiungi qualcosa), lingua italiano, Bundle ID `it.senzamappa.v2` (compare dopo il primo build firmato con il team a pagamento, oppure crealo in developer.apple.com → Identifiers), SKU a piacere.
2. In Xcode, in alto scegli **Any iOS Device (arm64)** come destinazione.
3. Menu **Product → Archive**. A fine archivio si apre l'Organizer.
4. **Distribute App → App Store Connect → Distribute**. Xcode firma e carica.
5. Dopo 5-15 minuti il build compare in App Store Connect → la tua app → **TestFlight**. La crittografia è già dichiarata (`ITSAppUsesNonExemptEncryption = NO`), quindi non chiede la conformità export.
6. **Test interno**: aggiungi te stesso (e fino a 100 persone del team) come tester interni. Ricevi la mail e installi da TestFlight sull'iPhone, senza revisione Apple.
7. Per amici esterni serve un gruppo di **test esterno**, che passa una revisione leggera di Apple al primo build.

Per ogni nuovo build: aumenta **Build** (Signing → General → Identity, o `CURRENT_PROJECT_VERSION`) e rifai Archive.
