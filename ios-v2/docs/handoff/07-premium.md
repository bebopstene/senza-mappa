# 7 · Free e premium, archivio, posti

## Cosa c'è
- **Foglio premium** (`Avvio/PremiumSheet.swift`): tabella free/premium per ogni punto del flusso. Ogni lucchetto (squadra da 4, automatici, nebbia, indizio, premiazione) apre questo foglio e poi si torna dov'eri.
- **Prova premium**: interruttore di test che sblocca tutto sul telefono. "Abbonati" è spento finché non c'è StoreKit.
- **Archivio** (`Avvio/ArchivioPosti.swift`): giri chiusi con punti, km e soste; un tap riapre riepilogo, mappa e carta; tieni premuto per cancellare (con conferma).
- **I posti**: posti visti (con quante volte) e "da provare", aggiungibili anche senza giro (cercati con Apple Maps). Niente mappa in questa sezione.
- Home: le "Ultime camminate" ora si toccano e mostrano i punti.

## Decisioni prese al posto tuo
- Pagamenti veri rimandati (prezzo e prova gratis da decidere): niente StoreKit, solo l'interruttore di test.
- Il passo "Con chi vai?" in premium toglie il limite di 3 amici.

## QA
- [ ] Ogni lucchetto apre lo stesso foglio; chiudendolo si torna dov'eri.
- [ ] Con Prova premium: automatici selezionabili all'avvio e nel menu, nebbia e indizio aperti, squadra oltre 3.
- [ ] Archivio: un giro chiuso si riapre sul riepilogo; cancellarlo lo toglie anche dalla home.
- [ ] I posti: aggiungi "da provare" un bar vero della tua città; quando ci fai una sosta passa tra i visti.

## Aperto
- StoreKit e prezzo, account e backend (login vero, squadre tra account, link con foto, sfida tra squadre, fog of war totale).
