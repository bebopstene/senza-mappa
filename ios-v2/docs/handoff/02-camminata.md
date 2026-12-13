# 2 · Camminata alla cieca

## Cosa c'è
Schermo verde acido, `Walk/CamminataView.swift` (`GiroInCorso`):
- In alto: casa (torna alla home, il giro resta aperto), punteggio live "Alla cieca · 23 punti", timer che non si ferma mai, **Menu**.
- Al centro: "Dove siamo? Non si sa.", la banda bendata (il terzo personaggio compare se ci sono amici), "6 punti segnati".
- Sotto: **Checkpoint** (grande, 96 pt), **Sosta**, e in fondo, lontani dalla sosta, **Passante** e **Chiudi**.
- Stato degli automatici/promemoria: "Auto · ultimo alle 21:14 · prossimo alle 21:24".
- Dopo ogni punto: timbro inclinato e barra "ANNULLA 5 s" con conto alla rovescia visibile.

**Menu** (`Walk/MenuGiro.swift`): Mi sono perso (−15), Mappa nella nebbia (Pro), Squadra (aggiungi/togli, 3 gratis), Checkpoint (a mano / promemoria 5-10-15' / automatici Pro), Schermo sempre acceso (default no), Annulla ultimo punto (anche dopo i 5 s, mai la partenza), Regole.

**Passante** (`PassanteSheet`): "Chi ha chiesto?" con i nomi della squadra. 0 punti, resta sulla mappa finale.

Riaprendo l'app con un giro aperto si torna dritti nella camminata.

## Decisioni prese al posto tuo
- Punteggio visibile durante il giro (nelle tavole "23 PUNTI"); il wireframe mostrava solo il numero di punti segnati. Ci sono entrambi.
- "Schermo sempre acceso" sta solo nel menu, senza la domanda all'avvio del wireframe. Default no.

## Review e correzioni
- I pannelli che si aprono dal menu (perso, nebbia, squadra) aspettano la chiusura del menu prima di aprirsi: SwiftUI non apre un foglio sopra un altro che si sta chiudendo.
- Il timbro non intercetta i tocchi: si può già premere Checkpoint mentre il timbro sfuma.

## QA
- [ ] Il timer continua anche uscendo e rientrando nell'app.
- [ ] Annulla entro 5 s toglie davvero il punto (il conteggio scende).
- [ ] Menu → Annulla ultimo punto funziona dopo i 5 s e non tocca la partenza.
- [ ] Schermo sempre acceso: lo schermo non si spegne; uscendo dal giro torna normale.
- [ ] Casa → home mostra "Giro aperto da …' · Riprendi".
- [ ] Nessuna schermata mostra mappe, coordinate o direzioni.
