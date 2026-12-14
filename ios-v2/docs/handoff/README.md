# Handoff app v2 — flussi della camminata

Un documento per flusso, scritti alla fine di ogni ciclo **codice → review → correzione → handoff**. Ognuno dice cosa c'è, dove sta nel codice, cosa è stato deciso al posto tuo, cosa provare nel QA e cosa resta aperto.

| # | Flusso | Documento | Codice principale |
|---|---|---|---|
| 0 | Basi comuni (dati, punteggio, GPS, rete, notifiche, Apple Maps) | [00-basi.md](00-basi.md) | `Model/` |
| 2 | Camminata alla cieca + menu + passante | [02-camminata.md](02-camminata.md) | `Walk/CamminataView.swift`, `Walk/MenuGiro.swift` |
| 3 | Checkpoint (timbro, troppo vicino, GPS incerto, sospeso, automatici) | [03-checkpoint.md](03-checkpoint.md) | `Walk/CamminataView.swift`, `Model/Servizi.swift` |
| 4 | Sosta in un foglio | [04-sosta.md](04-sosta.md) | `Walk/SostaSheet.swift` |
| 5 | Mi sono perso, sono in difficoltà, indizio, nebbia | [05-perso.md](05-perso.md) | `Walk/PersoFlow.swift`, `Walk/Indizio.swift` |
| 6 | Chiusura e rivelazione, carta, premiazione | [06-chiusura.md](06-chiusura.md) | `Walk/ChiusuraFlow.swift`, `Rivela/` |
| 7 | Free e premium, archivio, posti | [07-premium.md](07-premium.md) | `Avvio/PremiumSheet.swift`, `Avvio/ArchivioPosti.swift` |
| 8 | Correzioni dal primo QA (13/12) | [08-qa-13-12.md](08-qa-13-12.md) | vari |
| 9 | Collezioni nella home: tarocchi, posti, foto | [09-collezioni.md](09-collezioni.md) | `Model/Collezione.swift`, `Avvio/Tarocchi.swift`, `Avvio/FotoGalleria.swift` |

## Come fare il QA in un colpo solo

1. Build sul telefono (vedi `ios-v2/README.md`). Profilo → "Esci e rifai l'onboarding" se vuoi ripartire da zero.
2. Fai un giro vero di 20-30 minuti con almeno: 4 checkpoint (uno a meno di 200 m dal precedente), 1 sosta con foto, 1 passante, 1 "Mi sono perso" con mappa, la chiusura.
3. Per le funzioni premium: Home → Premium → **Prova premium** (interruttore di test). Poi prova automatici, nebbia, indizio, squadra da 4+, premiazione.
4. Per gli stati difficili: modalità aereo (senza rete), permesso posizione negato da Impostazioni, un checkpoint al chiuso (GPS incerto).

Le checklist di QA di ogni flusso sono in fondo ai singoli documenti.

## Stato della compilazione

13/12: build di controllo sul Mac di Stefano (Xcode 27.2, iPhone, senza firma) al commit 4dd45fe: BUILD SUCCEEDED al primo colpo, zero errori e zero warning nel codice Swift.

13/12 pomeriggio: correzioni del QA (commit 70b5348) compilate sul Mac dopo un solo ritocco (`annotationTitles` spostato sui segnaposto, commit b079fe0): BUILD SUCCEEDED, zero warning Swift.
