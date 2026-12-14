# Caravantic Board rev. 2 — istruzioni di progetto

Sistema di bordo per camper Fiat Ducato X244 (2005, 2.3 JTD), Marlin 65G: due schede, ognuna con un ESP32-C6-Zero (ESPHome), integrate in Home Assistant. Lingua della conversazione: italiano. **Documentazione di `board-h2o/` e README: inglese**, sintetica e schematica (tabelle, grafici mermaid).

## Dove sono le cose

- **`board-h2o/`** (acque chiare/grigie, pompa, motori; **rev. 1 realizzata**): `README.md` (panoramica), `requirements/` (indice + 5 aree: requisiti `H2O-<AREA>-NNN`, dimensionamento con i requisiti che lo generano, next step necessari / nice-to-have), `components.md`, `manufacturing/` (PDF schematico, BOM, pick&place, iBOM), `firmware/`, `sim/`, progetto EasyEDA `Caravantic_H2O.eprj2`.
- **`board-thunder/`** (shunt, inverter, relè globale; requisiti in bozza, ex `elettrica/`): `frd.md`, `components.md`, `schematic/`, `sim/` (formato italiano precedente), progetto EasyEDA `Caravantic Thunder.eprj2`.
- `docs/frd.md` — specifica funzionale **comune** (contesto, requisiti trasversali non ancora assegnati, punti aperti comuni, riuso, storico). **Riferimento normativo** insieme ai requisiti di scheda: ogni scelta hardware deve tracciare a un requisito (`REQ-*` o `H2O-*`).
- `docs/components.md` — registro componenti **comuni** (creato dalla skill `component-selection`; i componenti di scheda vanno nel `components.md` della scheda).
- `hardware/` — note comuni sul modulo ESP32-C6-Zero (a8), datasheet e backup EasyEDA. Un progetto EasyEDA per scheda, nella cartella della scheda (accessibile via MCP `easyeda-pro`); il vecchio `hardware/caravantic.eprj2` con entrambe le board è stato diviso il 2026-12-14.

## Regole di lavoro

1. **Un problema alla volta.** Resta sulla domanda posta; non anticipare problemi a valle se non richiesto.
2. **Requisito prima del componente.** Nessun part number senza requisito di riferimento; se manca, usa la skill `hardware-requirements-engineer`.
3. **Fonti.** Ogni dato numerico su cui poggia una decisione va confermato su datasheet del costruttore; per i dati critici serve una seconda fonte indipendente. Fonti deboli (forum, blog, rivenditori) vanno dichiarate come tali. Se non verificabile, dirlo.
4. **Stati:** `Confirmed` = deciso dall'utente; `Assumed` = ipotesi da confermare; `Open` = da risolvere. Non promuovere un `Assumed` a `Confirmed` senza conferma esplicita.
5. **Analisi critica:** evidenziare rischi, assunzioni fragili, problemi di implementazione.
6. Le convenzioni elettriche e di documentazione sono nella skill `caravantic-conventions`.

## Automazioni attive (`.claude/`)

- Hook `SessionStart`: riassume i punti aperti di `docs/` e `board-thunder/` e i next step necessari di `board-h2o/`.
- Hook `PreToolUse`: blocca modifiche ai file binari EasyEDA (`*.eprj2`).
- Hook `PostToolUse`: dopo ogni modifica a `*.md` in `docs/`, `board-h2o/`, `board-thunder/` verifica la coerenza dei requisiti: FRD di `docs/` e `board-thunder/` (ID duplicati, stato/priorità mancanti, OPEN/REQ orfani) e `board-h2o/requirements/` (ID `H2O-*` unici, priorità e stato validi, riferimenti non definiti, next step duplicati).
- Skill: `hardware-requirements-engineer`, `caravantic-conventions`, `component-selection`, `/schematic-review`.
- Agente: `datasheet-verifier` — verifica indipendente dei dati di componente.
