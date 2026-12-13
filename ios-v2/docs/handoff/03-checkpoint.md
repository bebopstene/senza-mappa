# 3 · Checkpoint

## Cosa c'è
In `Walk/CamminataView.swift` (`avviaCheckpoint`, `PannelloCheckpoint`):
1. **Cerco la posizione…** al massimo 10 s, con Annulla.
2. **Trovata** (precisione ≤ 50 m): salvataggio su disco, poi timbro "CHECKPOINT +2" (R6).
3. **Troppo vicino** (< 200 m dall'ultimo punto con posizione): salvato, timbro "0 punti".
4. **Posizione incerta** (> 50 m o niente): "Precisione 80 m. Prova all'aperto…", Riprova; dopo 2 tentativi compare **Salva e riprova dopo**.
5. **In sospeso**: l'ora è salvata; la posizione si ritenta da sola al rientro nell'app, solo se il punto ha meno di 5 minuti.
6. Permesso negato: il punto si salva con l'ora e senza posizione (0 punti).

**Promemoria** (free) e **automatici** (premium) in `Model/Servizi.swift`: notifica locale ripetuta ogni 5/10/15'. Il promemoria ricorda e basta; l'automatico, quando lo tocchi, apre il giro e segna il checkpoint da solo (tipo `checkpointAuto`). La regola dei 200 m vale anche per gli automatici.

## Decisioni prese al posto tuo
- **Niente posizione "Sempre"** per ora: gli automatici sono solo via notifica (il default premium deciso). Leggere in background ogni 10' richiede il permesso Sempre, background modes e una revisione Apple più severa.
- Ritento dei sospesi limitato a 5 minuti: dopo, la posizione di adesso non direbbe più dove eravate.
- La notifica "Un automatico è saltato" del wireframe non c'è: senza lettura in background l'app non sa che è saltato.

## Review e correzioni
- `StatoCheckpoint` conteneva una `CLLocation` ma deve essere `Equatable`: tolta, non serviva.
- Se annulli mentre cerca, la lettura in corso si chiude e il risultato arrivato tardi viene ignorato.

## QA
- [ ] Due checkpoint a 50 m l'uno dall'altro: il secondo dice "Troppo vicino".
- [ ] Al chiuso: compare "Posizione incerta", poi "Salva e riprova dopo" al secondo tentativo.
- [ ] Promemoria 5': arriva la notifica che vibra; toccandola si apre il giro.
- [ ] Automatici (Prova premium): toccando la notifica parte "Cerco la posizione…" e si segna "Automatico +2".
- [ ] Menu → cambia promemoria a metà giro: lo stato in alto si aggiorna.
