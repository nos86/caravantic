# Schematico A9 — Pompa acqua 12 V (interruttore low-side + misura di corrente)

Requisiti: REQ-EL-010 (pilotaggio on/off), REQ-EL-011 (misura di corrente), REQ-SW-002 (stato sicuro per sole reti passive); tutti **Assumed** finché non si misura la pompa (NEW-1). Registro componenti: [`../components.md`](../components.md), sezione "Pompa (A9)". Stessa famiglia di circuito del pistone (A2): le verifiche dei clone VBsemi (Q) e LX (INA180) valgono anche qui. Rev. 2026-10-26: verifica circuitale da screenshot dell'utente (nessuna lettura live via MCP), poi dimensionamento. **Designatori dello screenshot (Q7, U3, D9, …) collidono con quelli di `a2_valvola.md`**: il foglio è stato rinumerato dopo la divisione in due schede; non risolto qui.

## Ipotesi (tutte Assumed)

| # | Ipotesi | Se falsa |
|---|---|---|
| H1 | Pompa 12 V DC a spazzole, I_run ≤ 5 A, stallo ≤ 8 A | > 8 A: rivedere R7 (fondo scala ADC 9,8 A), MOSFET (T_J ≈ 140 °C a 10 A), D1, connettori P2/P3 |
| H2 | Comando solo on/off | PWM: spegnimento troppo lento (τ ≈ 125 µs), serve un driver di gate |
| H3 | Fusibile a monte, fuori scheda (come il pistone) | Nessuna protezione hardware da corto: serve un fusibile sulla scheda |
| H4 | Rail 10–14,6 V (16 V continui max), picchi ≈ 38 V (REQ-EL-002) | Altri range: rifare Vgs e zener |
| H5 | Spegnimento per sovracorrente e protezione a secco solo firmware | — |

## Circuito

```
+12V ── P2.1 (alimentazione pompa)                 +12V ── P3.1 (pompa +)
  │                                                   │
  ├── D1 SS56 (catodo +12V, anodo drain)              │   pompa
  ├── U2.4 (collettore TLP293)                        P3.2 (pompa −) ── drain Q7
  └── LED6 ── R8 4,7 kΩ ── drain Q7 (acceso con Q7 on)

OUT_PUMP_ENA ── R1 1 kΩ ── U2.1(A) ; U2.2(K) ─ GND
U2.3(E) ── R2 1 kΩ ── gate Q7 ; gate ── R3 47 kΩ ── source ; D2 zener 12 V (K = gate, A = source)
source Q7 ── R7 5 mΩ ── GND

IN+ (U3.3) ── R5 100 Ω ── source Q7 ; IN− (U3.4) ── R4 100 Ω ── GND ; C4 10 nF fra IN+ e IN−
U3 INA180A2 (G = 50), V+ = +5 V + C3 100 nF ; OUT ── R6 1 kΩ ── IN_PUMP_SENSE ; D3 zener 3,3 V (K = uscita) + C5 100 nF a GND
```

Net verso il resto: `OUT_PUMP_ENA` (GPIO, uscita, attivo alto), `IN_PUMP_SENSE` (ADC, 0,25 V/A), `+12V`, `+5V`, `GND`. **I due pin non sono ancora in `a8_mappa_pin.md`**: OUT_PUMP_ENA deve stare su un pin senza pull al reset (stato sicuro, REQ-SW-002).

## Verifica circuitale (2026-10-26)

Topologia corretta, nessun errore bloccante. Da verificare sul foglio reale: orientamento di D1, D2, D3 e LED6; che il filo verticale di R8 non abbia giunzione nell'incrocio con la linea +12 V verso P3.1; **significato di P2** ("Pump Power Supply" ma stessa rete `+12V` di P3.1: ingresso o presa dedicata?); pinout dell'INA180 clone LX (IN+ = pin 3, IN− = pin 4, come in `components.md`).

## Dimensionamento (calcolo mio su dati già registrati in `components.md`; nessun dato nuovo da datasheet)

Dati di base: Q = VBsemi IPD50N06S4L-12-VB (R_DS(on) 16 mΩ a caldo, Q_g 47 typ/70 max nC, C_iss 2650 pF, V_GS ±20 V, R_θJA 50 °C/W), T_amb 60 °C.

| Corrente | R7 5 mΩ | MOSFET: P / T_J | Uscita INA180 (0,25 V/A) |
|---|---|---|---|
| 5 A | 0,125 W | 0,40 W / ≈ 80 °C | 1,25 V |
| 8 A | 0,32 W | 1,0 W / ≈ 110–125 °C | 2,0 V |
| 10 A | 0,50 W | 1,6 W / ≈ 140 °C | 2,5 V (oltre 2,45 V: satura l'ADC) |

- **R7:** potenza ≥ 1 W (2512), 5 mΩ; disponibilità di un 5 mΩ nella famiglia RALEC già scelta per il pistone **non verificata**.
- **Gate:** V_GS ≈ 9,5 V a 10 V di rail, 11,4 V a 12 V; D2 limita a 12–12,6 V oltre 14 V (≪ ±20 V). Corrente in D2: ≤ 4 mA a 16 V (≈ 48 mW); nei picchi limitata dall'opto a ≈ 12 mA (≈ 144 mW per pochi ms, entro 200 mW SOD-323).
- **Opto TLP293:** I_F ≈ 2 mA (1,2 mA al V_OH minimo); I_C ≥ 0,2 mA richiesti per tenere 10 V su R3, margine ≥ 3,5×. **CTR a I_F 1–2 mA su temperatura e invecchiamento non verificato sulla curva.**
- **Accensione:** 35–50 µs. **Spegnimento:** τ = R3·C_iss ≈ 125 µs, con il Miller 300–400 µs; energia ≈ 5–12 mJ per spegnimento (stima mia) contro E_AS 125 mJ: ok per on/off, **non per PWM** (a 100 Hz ≈ 1 W di perdita).
- **D1 SS56 (SMA):** il drain si ferma a ≈ V_rail + 1 V, sotto i 60 V anche con picchi a 38 V; la corrente di 5 A in SMA **non è verificata sul datasheet**.
- **LED6/R8:** 1,7 mA a 10 V, 3 mA a 16 V; R8 < 45 mW (0805 ok); errore sulla misura ≈ 3 mA equivalenti, trascurabile.
- **Misura:** filtro differenziale 2×100 Ω + 10 nF, fc ≈ 80 kHz; filtro d'uscita R6/C5 fc ≈ 1,6 kHz. Il ginocchio morbido di D3 sposta la lettura di 5–10 mV a 2 V: assorbito dalla calibrazione. Offset INA180 ±150 µV max a V_S = 5 V (≈ 30 mA sullo shunt da 5 mΩ); sotto 30–50 mA la lettura non è affidabile.

## Da aggiungere / decidere

1. R7 con potenza ≥ 1 W; Kelvin: IN− preso dal pad di massa di R7, IN+ dal pad lato source.
2. Fusibile a monte di P2 dimensionato sulla pompa (NEW-1); corrente nominale di P2/P3.
3. Condensatore antidisturbo (EMI delle spazzole) sui morsetti P3, valore da definire con la pompa reale.
4. Pin `OUT_PUMP_ENA` e `IN_PUMP_SENSE` in `a8_mappa_pin.md`.
5. Soglie firmware (sovracorrente e corrente a secco) da impostare **solo dopo** la misura della pompa.
