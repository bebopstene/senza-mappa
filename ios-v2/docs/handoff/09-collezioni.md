# 09 · Collezioni nella home: tarocchi, posti, foto (13/12)

Nella home, sotto "Parti", tre tessere: **Tarocchi**, **Posti**, **Foto**. Archivio e Premium restano sotto, in piccolo.

## Tarocchi collezionabili
- `Model/Collezione.swift`: 22 arcani (0–XXI), ognuno con un traguardo. I numeri (`Statistiche`) si ricalcolano da tutti i giri chiusi, come il punteggio: niente da salvare.
- `Avvio/Tarocchi.swift`: griglia a due colonne. Carta presa = fronte colorato col personaggio; carta coperta = dorso nero con "?", barra e "3 / 10". Tocca una carta per vederla grande con il traguardo.
- Lista e soglie su Notion, pagina privata in bozza "Senza Mappa · Tarocchi collezionabili": https://app.notion.com/p/4358af880b2b81c4ae44fd946be27260 — quando la cambi, riporto le modifiche nel codice.

Decisioni prese al posto tuo: tutte le carte visibili anche ai free (da decidere su Notion), soglie km 10/100/500/1000, nessun traguardo sul bere (Apple 1.4.3), personaggi = blob provvisori.

## Posti tracciati
Il foglio "I posti" ha ora una mappa in cima con tutti i posti: corallo col numero di visite = visti, bianco tratteggiato con la stella = da provare, nome sotto. Sotto resta la lista.
Regola R4: con un giro aperto la mappa non si vede (c'è una riga che lo spiega).

## Galleria foto
- `Avvio/FotoGalleria.swift`: tutte le foto delle soste in una griglia a tre colonne, miniature ridotte in sottofondo.
- Tocca una foto: si apre grande con il **watermark** (adesivo acido "SENZA MAPPA", posto e data su pillola nera, Viandante bendato in alto a destra), larga 1080 px.
- **Condividi** apre il foglio di condivisione di iOS (Instagram, WhatsApp, Messaggi, salva in Foto…). Si condivide solo la versione col bollo.

## QA
- [ ] Home: le tre tessere stanno sopra Archivio e Premium, niente si taglia.
- [ ] Tarocchi: dopo un giro chiuso Il Viandante è girato; le altre mostrano barra e conteggio giusti.
- [ ] Posti: mappa con visti e da provare; con un giro aperto la mappa sparisce.
- [ ] Foto: griglia fluida; la foto aperta ha il bollo; Condividi su Instagram o WhatsApp funziona.
