# 5 · Mi sono perso (e 5b indizio)

## Cosa c'è
`Walk/PersoFlow.swift`, dal menu. Le uscite hanno il costo scritto prima del tap, dalla più nobile:
1. **Ho chiesto a un passante** (0): apre "Chi ha chiesto?".
2. **Indizio a parole** (−5, premium, max 3 a giro): "Cosa vedete intorno?" (facoltativo) → Chiedi → "Indizio 1 di 3" → "Più chiaro · indizio 2 (−5)". Dopo 3 resta la mappa.
3. **Mappa per 30 secondi** (−15): conferma → la penalità si salva prima → la mappa con la tua posizione resta finché tieni premuto, al massimo 30 s. Lasci e si chiude → "Mappa chiusa. Il timer non si è mai fermato."
4. **Sono in difficoltà**: mappa senza penalità e senza timer, "Prepara/Condividi la mia posizione" (link Apple Maps), "Chiama il 112". Il giro resta aperto.

Senza rete: "Mappa non disponibile. Niente mappa, niente penalità."

**Mappa nella nebbia** (premium, `Walk/Indizio.swift` → `NebbiaSheet`): vista satellite senza nomi di vie, coperta di nero tranne un quadrato da 50 m per ogni punto segnato (griglia fissa). Zoom bloccato, si può solo spostare. Niente GPS dal vivo, niente percorso.

## Decisioni prese al posto tuo
- **L'indizio non usa un'AI.** Un'AI vera ha bisogno di un server con la chiave, che non c'è. Per ora gli indizi li scrive l'app con regole: (1) quanto siete lontani a parole e se vi avvicinate, (2) se l'arrivo è davanti, di lato o alle spalle rispetto a come vi siete mossi, (3) un posto riconoscibile vicino all'arrivo. Niente numeri né nomi di vie. Se non trova l'arrivo sulla mappa, niente indizio e niente penalità.
- "Sono in difficoltà" lascia una traccia (punto `difficolta`, 0 punti) per sapere che la mappa è stata aperta.
- Penalità fissa −15, come deciso.

## Review e correzioni
- Nella nebbia, quadrati che si sovrapponevano disegnavano buchi "a scacchi" (regola pari/dispari dei poligoni): ora i quadrati stanno su una griglia fissa da 50 m e non si sovrappongono mai.
- Il foglio della mappa 30 s non si chiude trascinando verso il basso, così non si scappa senza che la mappa si chiuda.

## QA
- [ ] Mappa 30 s: il punteggio scende di 15 appena confermi, prima della mappa.
- [ ] Lasciando il dito la mappa si chiude; dopo 30 s si chiude comunque.
- [ ] Modalità aereo → "Mappa non disponibile", punteggio invariato.
- [ ] Indizi (Prova premium, arrivo trovato): 3 indizi diversi, −5 ciascuno, poi solo la mappa.
- [ ] Nebbia: si vedono solo i quadrati dei punti, niente nomi di vie, lo zoom non cambia.
- [ ] Sono in difficoltà: la mappa si apre gratis; "Chiama il 112" apre il telefono.
