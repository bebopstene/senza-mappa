# Senza Mappa · costruttore flussi (plugin Figma)

Costruisce nel file Figma "Senza Mappa" le sezioni 3–7 dei flussi v2 e la pagina "Mappa e handoff".
Serve perché il collegamento MCP di Figma sul piano Starter si ferma a 20 chiamate al mese.

## Come si lancia (Figma desktop)
1. Apri il file Senza Mappa in Figma desktop (non nel browser).
2. Menu Figma → Plugins → Development → Import plugin from manifest… e scegli `manifest.json` di questa cartella.
3. Plugins → Development → "Senza Mappa · costruttore flussi". Ci mette circa un minuto.
4. Alla fine compare un messaggio in basso: "Fatto…" oppure l'elenco degli errori.

## Cosa fa
- Corregge colori dei componenti, cerchio "indietro", selettore e posizione della nota dell'Avvio.
- Aggiunge 4 icone in Fondamenta (casa, chevron-destra, condividi-posizione, telefono).
- Flussi: crea 3 · Camminata, 4 · Sosta, 5 · Mi sono perso, 6 · Chiusura e rivelazione, 7 · Collezioni, sotto le sezioni 1–2, con frecce, link del prototipo e note di handoff.
- Mappa e handoff: mappa di tutti i flussi, regole e domande aperte.

Si può rilanciare: rifà solo le sezioni 3–7 che sono incomplete, nel punto dove le hai spostate, e aggiorna la mappa dei flussi. Le sezioni complete e le 1–2 non le tocca.

17/12: corretto l'errore del primo lancio ("object is not extensible": il plugin attaccava dati ai nodi Figma, che nei plugin veri non si può).
