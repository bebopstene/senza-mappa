> **Aggiornato il 13/12 dopo il QA:** voto rifatto a cerchi grandi, "Minimarket" diventa "Market", foto ridotta in sottofondo. Dettagli in [08-qa-13-12.md](08-qa-13-12.md).

# 4 · Sosta

## Cosa c'è
Un solo foglio, `Walk/SostaSheet.swift`:
- "Sosta n. 2", timer, "So-sta!" con l'Oste.
- **Categoria**: Minimarket, Bar, Pub, Gelato, Forno, Parco, Altro.
- **Nome**: all'apertura legge la posizione e propone "Trovato qui vicino": prima un posto già visto entro 40 m, poi i posti di Apple Maps entro 60 m. "Non è lui" li scarta. Si può sempre scrivere a mano. Senza rete: "Nessuna rete: scrivi il nome".
- **Voto** 1-5, facoltativo (si toglie ritoccandolo).
- **Foto** facoltativa: Scatta (fotocamera) o Dalla galleria. JPEG ridotto a 1600 px, salvato fuori dal database.
- **Segna la sosta**: salva su disco, poi timbro "SOSTA SEGNATA · Bar · Bar Sole · 4 su 5" con Annulla 5 s.

Ogni sosta crea o aggiorna un `Posto` (riconosciuto entro 40 m), che finisce nella sezione I posti.

## Decisioni prese al posto tuo
- Niente contatore di birre o consumazioni (decisione Apple 1.4.3).
- "Pub" aggiunto alle categorie del wireframe (c'era nelle tavole stile A).
- Se il GPS non ha ancora risposto quando premi "Segna", aspetta al massimo 3 s, poi salva in sospeso.

## Review e correzioni
- Il salvataggio poteva partire prima che la lettura aperta all'inizio finisse, lasciando la sosta senza posizione: aggiunta l'attesa breve.
- Aggiunta la frase per il permesso fotocamera (`NSCameraUsageDescription`), senza la quale l'app si chiude al primo scatto.

## QA
- [ ] In un bar: il nome proposto è giusto o nella lista.
- [ ] Tornando nello stesso posto in un altro giro, il nome viene proposto per primo.
- [ ] Foto da fotocamera e da galleria; la X la toglie.
- [ ] Modalità aereo: compare "Nessuna rete" e la sosta si salva lo stesso.
