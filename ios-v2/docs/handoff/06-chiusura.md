> **Aggiornato il 13/12 dopo il QA:** niente più "Siete arrivati?" né Riapri 10 s. Si tiene premuto 3 s e si va dritti alla rivelazione. Mappa finale rifatta in stile gioco. Dettagli in [08-qa-13-12.md](08-qa-13-12.md).

# 6 · Chiusura e rivelazione

## Cosa c'è
**Chiusura** (`Walk/ChiusuraFlow.swift`), dal tasto Chiudi:
1. Tieni premuto 3 s, con la barra che si riempie. Lasci e non succede niente.
2. "Siete arrivati a Bar Sole?" → Sì, siamo qui / No, chiudi dove siamo / Continua a camminare. Si legge la posizione e si salvano punto d'arrivo e chiusura (se il GPS non risponde ma dici "Sì", vale la posizione dell'arrivo scelto).
3. "CHIUSO" con **Riapri 10 s**: riaprendo, il punto d'arrivo sparisce e i promemoria ripartono.

**Rivelazione** (`Rivela/RivelaView.swift`):
1. "Ecco dove siete stati" → **Rivela**. Intanto calcola il percorso a piedi (Apple Maps) e quello più corto partenza → arrivo.
2. **Mappa**: il vostro giro in corallo, il più corto in blu tratteggiato, i punti dove li avete segnati (le soste con la loro foto).
3. **Riepilogo**: punti totali, km e durata, checkpoint e soste, righe del punteggio, quanto avete camminato in più della strada più corta.
4. **La vostra carta** (`Rivela/Carta.swift`): un arcano del mazzo (8 personaggi), pescato a caso ma fisso per quel giro; si condivide come immagine.
5. **Premiazione** (premium, se ci sono amici): passa il telefono, ognuno vota il momento migliore tra soste, passanti, mappe e indizi.

Senza rete: punti subito, il percorso si calcola appena torna la rete (anche riaprendo il giro dall'archivio).

## Decisioni prese al posto tuo
- **Link condivisibile non ancora**: nella v1 i dati stanno nel link; con le foto (che il link deve mostrare di default) serve un server. Per ora si condivide la carta come immagine.
- **Carta pescata** (domanda aperta "fissa o pescata"): pescata, ma stabile per ogni giro.
- Badge e statistiche premium: solo annunciati nel riepilogo.
- Notifica "Il vostro giro è pronto" quando torna la rete: non c'è, il percorso si calcola quando riapri il riepilogo.

## Review e correzioni
- La rivelazione dall'archivio partiva sempre da "Rivela": ora, se il percorso è già calcolato, si apre sul riepilogo.
- L'hash per pescare la carta usava `hashValue`, che in Swift cambia a ogni avvio: sostituito con una somma stabile dei caratteri dell'id.

## QA
- [ ] Lasciando prima di 3 s non si chiude niente.
- [ ] Riapri entro 10 s: si torna nel giro, il timer non si è fermato.
- [ ] Mappa: percorso e punti nei posti giusti; foto delle soste visibili.
- [ ] Riepilogo: i conti tornano con il QA dei checkpoint (+2, 0 per troppo vicino, −15 per la mappa).
- [ ] Condividi la carta su WhatsApp: arriva come immagine nitida.
- [ ] Premiazione con 2 amici: ognuno vota, il vincitore è quello più votato.
