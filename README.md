# Senza Mappa

**A walking game for groups of friends: cross the city without a map, log your stops with one tap, and see the route you actually walked only at the end.**

Live: https://senza-mappa.vercel.app

"Senza mappa" is Italian for "without a map". The app was born from a real group walk across Milan with one rule: no Google Maps. Along the way the group stops at *bangla*, Milanese slang for the small neighborhood corner shops that sell cold beer. At the end everyone wants to know where they went and where they stopped, but fitness apps don't understand stops, and map apps break the rule of the game.

Senza Mappa solves this without continuous GPS tracking. One person (the "marker") logs points with a tap: shop stops, checkpoints along the way, and moments when the group asked a passer-by for directions. When the walk ends, the app rebuilds the route along real streets from those points and reveals it on a map, next to the shortest possible route.

> The interface is in Italian by design: the users are an Italian group of friends. This README is in English; the product spec in [`docs/PRD.md`](docs/PRD.md) is in Italian.

## How a walk works

1. **Start:** enter the team's nicknames (2–12) and tap "Parti". The first point is saved.
2. **Walk and log:** the screen shows no map, only a timer, counters and big buttons.
   - **Checkpoint** every few minutes (a reminder buzzes; a checkpoint is also saved automatically when the app comes back to the foreground).
   - **Bangla** when entering a shop: name suggested from OpenStreetMap, beers per person, a 1–5 rating. Everything after the tap is skippable.
   - **Passante** when the group asks a passer-by for directions.
   - **"Mi sono perso"** ("I'm lost") as a last resort: it shows your position for 30 seconds and costs points.
3. **Finish:** hold "Chiudi" for one second (a single tap never closes the walk).
4. **Reveal:** the route is drawn along walkable streets, with numbered stops, the optimal route overlaid, the detour in km and %, stats, shop awards and the final score.
5. **Fix and share:** move or delete wrong points (the route recalculates), then share a read-only link, a poster-style PNG or a GPX track.

## Features

- **Blind mode by default:** before the walk ends no screen shows maps, coordinates or directions. The only exception is an optional *fog map* that reveals just a 50 m square around each point already logged, zoom-locked and without street names, so it can't be used to navigate.
- **No continuous tracking:** location is read only on a tap or when the app returns to the foreground. This is more reliable in a web app with the screen off, and it fits the game.
- **GPS accuracy check:** each tap reads the position for up to 10 s and keeps the best fix; above 50 m the user can retry or save anyway.
- **Offline first:** every point is written to IndexedDB before it is confirmed on screen. Walks survive no signal and a closed browser, and an interrupted walk reopens where it left off. Undo is available for 5 seconds after each point.
- **Scoring that rewards exploring, not drinking:**

  | Event | Points |
  | --- | --- |
  | Shop visited | +10 (+5 if the group has never been there) |
  | Passer-by asked | +5 to the team, +5 to who asked |
  | Checkpoint at least 200 m from the previous one | +2 |
  | Each km walked | +3 |
  | "I'm lost" | −15 |
  | Beers | 0, shown only in the summary |

  The score is never stored: it is recalculated from the data, so changing the weights updates past walks too.
- **Places archive:** shops seen and "to try", free or paid restrooms, recognized automatically when a check-in falls within ~40 m of a saved place.
- **Extra players** can join mid-walk; their entry point and time show on the map, poster, GPX and score.
- **Sharing without a backend:** the closed walk is compressed into the URL fragment (`#/v/...`), which never reaches the server. Shop names are hidden by default ("BANGLA 1, 2…") so real businesses aren't exposed to public judgment.
- **Import and export:** single walk as JSON, full backup, shared link.
- **Private iOS app** (Capacitor) with real haptics, checkpoint reminders as notifications with the screen off, native GPS, a Live Activity on the lock screen and Dynamic Island, and Siri/Shortcuts commands for "Checkpoint" and "Bangla". See [`docs/IOS.md`](docs/IOS.md).

## Tech stack

- Vite, React 18, TypeScript, Tailwind CSS v4
- Dexie (IndexedDB) for local data, `vite-plugin-pwa` for installation and offline use
- MapLibre GL with OpenFreeMap tiles; Overpass API for nearby shop names
- `/api/route`: a Vercel function that proxies walking directions. It uses OpenRouteService when `ORS_API_KEY` is set (the key stays server-side), otherwise the public OSRM foot router at routing.openstreetmap.de. Inputs are validated, distances capped and requests rate-limited so it can't be abused as a free proxy. The client splits long walks into segments and draws a straight line only if a segment fails.
- Capacitor 8 for the iOS shell (Swift for the Live Activity widget and App Intents)
- Vitest + fake-indexeddb for unit tests (scoring, routing, backup, walk logic, fog grid)

Visual style: brutalism on concrete. 3 px black borders, square corners, hard offset shadows, Archivo Black and Space Mono, primary buttons at least 64 px tall for use while walking.

## Getting started

```bash
npm install
npm run dev     # development server (the /api/route function runs only on Vercel or with `vercel dev`)
npm test        # unit tests
npm run build   # typecheck + production build
```

Optional environment variable (server only, see `.env.example`):

| Variable | Notes |
| --- | --- |
| `ORS_API_KEY` | OpenRouteService key for walking routes. Without it, the public OSRM router is used. |

Deploy: Vercel connected to this repo (Vite preset). Every push to `main` goes live; every pull request gets a preview link to test on a phone outdoors with real GPS.

## Docs

- [`docs/PRD.md`](docs/PRD.md): product spec (problem, hypotheses to validate, requirements, scoring, success metrics), in Italian
- [`docs/IOS.md`](docs/IOS.md): building and installing the private iOS app, in Italian
- [`CLAUDE.md`](CLAUDE.md): product rules that must not break and decisions taken against the PRD

## Privacy

All walk data stays on the device. There are no accounts and no analytics. Shared links carry the data in the URL fragment, which browsers don't send to the server, and they are marked `noindex`.
