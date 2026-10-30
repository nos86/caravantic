# Schematico A9 — Pompa acqua 12 V (interruttore low-side + misura di corrente)

Requisiti: REQ-EL-010 (pilotaggio on/off), REQ-EL-011 (misura di corrente), REQ-SW-002 (stato sicuro per sole reti passive); tutti **Assumed** finché non si misura la pompa (NEW-1). Registro componenti: [`../components.md`](../components.md), sezione "Pompa (A9)". Stessa famiglia di circuito del pistone (A2): le verifiche dei clone VBsemi (Q) e LX (INA180) valgono anche qui. Rev. 2026-10-26: verifica circuitale da screenshot dell'utente (nessuna lettura live via MCP), poi dimensionamento. **Rev. 2026-10-28: designatori riallineati alla netlist `Hydronic System.tel`** (foglio rinumerato dopo la divisione in due schede). Corrispondenza vecchio → nuovo: Q7→**Q2**, R7→**R20**, R1→**R13**, R2→**R14**, R3→**R15**, D2 (zener gate)→**D5**, R4→**R16**, R5→**R19**, C4 (10 nF)→**C3**, R6→**R17**, D3 (zener 3,3 V)→**D6**, C5→**C4**, D1 (SS56)→**D3**, LED6→**LED2**, R8→**R11**; U2, U3, P2, P3 invariati. Nei fogli `a2_valvola.md` e simili i vecchi designatori Q7/U3/D9… non sono più quelli della pompa. La netlist non contiene part number (solo footprint/valore): i P/N restano quelli di `components.md`.

## Ipotesi (tutte Assumed)

| # | Ipotesi | Se falsa |
|---|---|---|
| H1 | Pompa 12 V DC a spazzole, I_run ≤ 5 A, stallo ≤ 8 A | > 8 A: rivedere R20 (fondo scala ADC ≈ 9,8 A nominale, ≈ 10,7 A con il filtro 2×100 Ω), MOSFET (T_J ≈ 140 °C a 10 A), D3, connettori P2/P3 |
| H2 | Comando solo on/off | PWM: spegnimento troppo lento (τ ≈ 125 µs), serve un driver di gate |
| H3 | Fusibile a monte, fuori scheda (come il pistone) | Nessuna protezione hardware da corto: serve un fusibile sulla scheda |
| H4 | Rail 10–14,6 V (16 V continui max), picchi ≈ 38 V (REQ-EL-002) | Altri range: rifare Vgs e zener |
| H5 | Spegnimento per sovracorrente e protezione a secco solo firmware | — |

## Circuito

```
+12V ── P2.1 (alimentazione pompa)                 +12V ── P3.1 (pompa +)
  │                                                   │
  ├── D3 SS56 (catodo +12V, anodo drain)              │   pompa
  ├── U2.4 (collettore TLP293)                        P3.2 (pompa −) ── drain Q2
  └── LED2 ── R11 4,7 kΩ ── drain Q2 (acceso con Q2 on)

OUT_PUMP_ENA ── R13 1 kΩ ── U2.1(A) ; U2.2(K) ─ GND
U2.3(E) ── R14 1 kΩ ── gate Q2 ; gate ── R15 47 kΩ ── source ; D5 zener 12 V (K = gate, A = source)
source Q2 ── R20 5 mΩ ── GND

IN+ (U3.3) ── R19 100 Ω ── source Q2 ; IN− (U3.4) ── R16 100 Ω ── GND ; C3 10 nF fra IN+ e IN−
U3 INA180A2 (G = 50), V+ = +5 V (condensatore locale 100 nF: vedi verifica netlist) ; OUT (U3.1) ── R17 1 kΩ ── IN_PUMP_SENSE ; D6 zener 3,3 V (K = uscita) + C4 100 nF a GND
```

Net verso il resto: `OUT_PUMP_ENA` (GPIO, uscita, attivo alto, modulo U12 pin 16), `IN_PUMP_SENSE` (ADS1115 U16 pin 6 = **AIN2**, 0,25 V/A nominali / 0,229 V/A effettivi col filtro 2×100 Ω), `+12V`, `+5V`, `GND`. I due segnali sono in `a8_mappa_pin.md` (rev. 2026-10-28). `OUT_PUMP_ENA` sta su un pin senza pull al reset (stato sicuro, REQ-SW-002).

## Verifica circuitale (2026-10-26)

Topologia corretta, nessun errore bloccante. Da verificare sul foglio reale: orientamento di D1, D2, D3 e LED6; che il filo verticale di R8 non abbia giunzione nell'incrocio con la linea +12 V verso P3.1; **significato di P2** ("Pump Power Supply" ma stessa rete `+12V` di P3.1: ingresso o presa dedicata?); pinout dell'INA180 clone LX (IN+ = pin 3, IN− = pin 4, come in `components.md`).

## Verifica sulla netlist (2026-10-28)

Netlist `Hydronic System.tel`, net per net. **Topologia confermata, nessun errore di collegamento.** Riscontri:

- `OUT_PUMP_ENA` (U12.16) → R13 1 kΩ → U2.1 (A); U2.2 (K) a GND; U2.4 (C) a +12V; U2.3 (E) → R14 1 kΩ → gate Q2.1; R15 47 kΩ gate-source; D5.1 (gate) / D5.2 (source): con la convenzione pin 1 = catodo degli altri diodi della netlist il catodo è sul gate (**orientamento da confermare sul simbolo**). Stato sicuro per sola rete passiva: confermato (opto spento a GPIO basso/flottante, R15 scarica il gate).
- Q2 (TO-252-2): pin 1 = G, 2 = D, 3 = S: coerente col pinout da riconfermare sul datasheet NCE (vedi `components.md`).
- Drain (`$5N36`): P3.2, D3.2 (anodo), LED2.2, Q2.2. D3.1 (catodo) e P3.1 su +12V: ricircolo nel verso corretto. LED2.1 → R11 → +12V.
- Shunt: R20.2 = source (`$5N32`, con R15, D5, R19), R20.1 = GND. R19 100 Ω → U3.3 (IN+), R16 100 Ω → GND e U3.4 (IN−), C3 10 nF fra i due nodi: polarità corretta (tensione positiva su IN+). U3 pin 1 = OUT, 2 = GND, 3 = IN+, 4 = IN−, 5 = V+ (+5V): è il **pinout A** dell'INA180 (verificato su TI SBOS741H, §6, fig. 6-1); il pinout B ha un'altra disposizione → ordinare **INA180A2**, non INA180B2.
- Uscita: U3.1 → R17 1 kΩ → `IN_PUMP_SENSE` con C4 100 nF e D6 (K = segnale, A = GND) → **U16.6 = AIN2 dell'ADS1115** (U16: ADDR→3V3 = 0x49, VDD = 3V3; ALERT non collegato). La documentazione dava A3: **ora A2**.
- Condensatore locale su V+ di U3: nella netlist **non c'è un 100 nF dedicato riconoscibile** (la vecchia C3 100 nF è diventata il condensatore differenziale C3 10 nF); sul rail +5V ci sono C2, C6, C9, C12 da 100 nF di cui non si vede l'assegnazione: **verificare in layout che uno stia entro pochi mm da U3.5**.
- P2.1 e P3.1 sono la **stessa rete +12V** della scheda (P2.2 = GND): P2 non è un ingresso isolato ma un secondo punto di presa sul rail comune.

**Difetto/rischio D-A9-1 (media, correggibile in schema): resistori in serie agli ingressi dell'INA180 troppo alti.** TI SBOS741H §9.1.3 prescrive R_F ≤ 10 Ω per lato; qui R19/R16 = 100 Ω. Per l'A2 (R_INT = 10 kΩ, Tab. 9-1) il fattore di errore di guadagno (eq. 4) è 1111/(R_F + 1111) = **0,917 con 100 Ω → −8,3 %** (0,991 con 10 Ω, come indicato da TI). Effetto (mio calcolo da eq. 4): sensibilità effettiva 50 × 5 mΩ × 0,917 = **0,229 V/A** invece di 0,25; 5 A → 1,15 V, 8 A → 1,84 V, 9,8 A → 2,25 V, fondo scala 2,45 V a 10,7 A; offset in ingresso equivalente 150 µV / (5 mΩ × 0,917) ≈ 33 mA invece di 30 mA. L'errore è sistematico e assorbito dalla calibrazione a fondo scala (già prevista, EL-011), ma si somma alla tolleranza dei due resistori e alla R_INT (non specificata) e vanifica la stima di errore ±1 % del registro. **Correzione proposta:** R19 = R16 = 10 Ω e C3 = 100 nF (stessa fc ≈ 80 kHz, errore 0,9 %); gli ingressi reggono già ±26 V (abs. max) quindi i 100 Ω non servono come protezione. Stesso difetto sui canali valvola e pistone (altre sezioni).
- **Rischio D-A9-2 (bassa):** il fondo scala dell'ADS1115 deve essere ±4,096 V (non ±2,048 V): con ±2,048 V la lettura satura a 8,9 A (0,229 V/A), appena sopra lo stallo assunto di 8 A. L'ingresso dell'ADS1115 non deve superare VDD + 0,3 V (3,6 V): D6 3,3 V + R17 lo garantiscono. Il limite 2,45 V di REQ-EL-011 era dell'ADC nativo dell'ESP32; con l'ADS1115 non vincola più, ma resta come margine.
- **Rischio D-A9-3 (bassa):** il rank CTR del TLP293 non è nella netlist; con CTR alto la corrente continua in D5 con rail ≥ 14 V può superare i 4 mA stimati (fino a ≈ 12 mA, ≈ 150 mW): al limite del SOD-323 a 60 °C. Scegliere un rank medio o verificare al banco.
- **Nota (bassa):** R11 è ora 0402 (62,5 mW nominali, ≈ 42 mW a 16 V) invece di 0805.
- **Fuori sezione (segnalato):** R36 (probabile shunt pistone) è 5 mΩ nella netlist, non 3 mΩ; R45 + R47 + R50 in serie (probabile shunt valvola) fanno 15 mΩ, non 18 mΩ.

## Dimensionamento (calcolo mio su dati già registrati in `components.md`; nessun dato nuovo da datasheet)

Dati di base: Q = VBsemi IPD50N06S4L-12-VB (R_DS(on) 16 mΩ a caldo, Q_g 47 typ/70 max nC, C_iss 2650 pF, V_GS ±20 V, R_θJA 50 °C/W), T_amb 60 °C.

| Corrente | R20 5 mΩ | MOSFET: P / T_J | Uscita INA180 (0,25 V/A nominali; 0,229 V/A effettivi col filtro 2×100 Ω: vedi verifica netlist) |
|---|---|---|---|
| 5 A | 0,125 W | 0,40 W / ≈ 80 °C | 1,25 V |
| 8 A | 0,32 W | 1,0 W / ≈ 110–125 °C | 2,0 V |
| 10 A | 0,50 W | 1,6 W / ≈ 140 °C | 2,5 V (oltre 2,45 V: satura l'ADC) |

- **R20:** potenza ≥ 1 W (2512), 5 mΩ; disponibilità di un 5 mΩ nella famiglia RALEC già scelta per il pistone **non verificata**.
- **Gate:** V_GS ≈ 9,5 V a 10 V di rail, 11,4 V a 12 V; D5 limita a 12–12,6 V oltre 14 V (≪ ±20 V). Corrente in D5: ≤ 4 mA a 16 V (≈ 48 mW); nei picchi limitata dall'opto a ≈ 12 mA (≈ 144 mW per pochi ms, entro 200 mW SOD-323).
- **Opto TLP293:** I_F ≈ 2 mA (1,2 mA al V_OH minimo); I_C ≥ 0,2 mA richiesti per tenere 10 V su R15, margine ≥ 3,5×. **CTR a I_F 1–2 mA su temperatura e invecchiamento non verificato sulla curva.**
- **Accensione:** 35–50 µs. **Spegnimento:** τ = R15·C_iss ≈ 125 µs, con il Miller 300–400 µs; energia ≈ 5–12 mJ per spegnimento (stima mia) contro E_AS 125 mJ: ok per on/off, **non per PWM** (a 100 Hz ≈ 1 W di perdita).
- **D3 SS56 (SMA):** il drain si ferma a ≈ V_rail + 1 V, sotto i 60 V anche con picchi a 38 V; la corrente di 5 A in SMA **non è verificata sul datasheet**.
- **LED2/R11:** 1,7 mA a 10 V, 3 mA a 16 V; R11 < 45 mW (ora 0402, 62,5 mW nominali: ok, margine ridotto a 16 V; 0805 sarebbe più largo); errore sulla misura ≈ 3 mA equivalenti, trascurabile.
- **Misura:** filtro differenziale 2×100 Ω + 10 nF, fc ≈ 80 kHz; filtro d'uscita R17/C4 fc ≈ 1,6 kHz. Il ginocchio morbido di D3 sposta la lettura di 5–10 mV a 2 V: assorbito dalla calibrazione. Offset INA180 ±150 µV max a V_S = 5 V (≈ 30 mA sullo shunt da 5 mΩ); sotto 30–50 mA la lettura non è affidabile.

## Da aggiungere / decidere

1. R20 con potenza ≥ 1 W; Kelvin: IN− preso dal pad di massa di R20, IN+ dal pad lato source.
2. Fusibile a monte di P2 dimensionato sulla pompa (NEW-1); corrente nominale di P2/P3.
3. Condensatore antidisturbo (EMI delle spazzole) sui morsetti P3, valore da definire con la pompa reale.
4. Pin `OUT_PUMP_ENA` e `IN_PUMP_SENSE` in `a8_mappa_pin.md`.
5. Soglie firmware (sovracorrente e corrente a secco) da impostare **solo dopo** la misura della pompa.
