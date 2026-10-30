# Schematico A2 — Stadio valvola motorizzata (pagina 3 del foglio EasyEDA)

Requisiti: REQ-EL-003 (pilotaggio valvola con misura di corrente, Confirmed), REQ-SW-002 (stato sicuro per sole reti passive). Registro componenti: [`../components.md`](../components.md), sezione "Stadio valvola (EL-003)" e verifiche della pagina 3. **Rev. 2026-10-28: designatori riallineati alla netlist `Hydronic System.tel`** (ricostruzione da net e valori; i part number non sono nella netlist). Circuito verificato net per net: nessun errore di collegamento nello stadio; **un difetto bloccante a monte: la net `Vmot` non ha alcuna sorgente** (vedi "Punti aperti"). Cambi rispetto alla rev. 2026-10-15: shunt da 1 × 18 mΩ a **3 × 5 mΩ in serie (15 mΩ)**; LED separati con una resistenza ciascuno; pin CN5 = rosso/blu/nero. Tabella di corrispondenza vecchi → nuovi designatori in fondo.

Scelte dell'utente: due interruttori high-side discreti (P-MOSFET + BSS138); P-MOSFET HXY `DMP4065S-7-HXY` (dati solo da listino); op-amp di misura separato da quello del pistone; alimentazione dalla linea `Vmot` (rail attuatori, la stessa del pistone: U6.4, contatti di K3, D9; presenza monitorata da `SIG_ACT_RAIL`).

## Valvola e cablaggio (ipotesi da verificare col multimetro, OPEN-04)
U.S. Solid 1/2", 9–24 V, 3 fili con finecorsa interni: **nero = −, rosso = apre, blu = chiude**. Corrente a 12 V non dichiarata: marcia 0,5 A, picco/stallo 2 A (**Assumed**). Se il lato spento può salire verso Vmot attraverso il motore o i finecorsa, serve un N-MOSFET di pull-down per filo (mezzo ponte).

**Connettore CN5 (3 poli, 5,08 mm, 2EDGRC-5.08-3P):** pin 1 = **rosso** (apre, Q6), pin 2 = **blu** (chiude, Q8), pin 3 = **nero** (ritorno, shunt R45–R47–R50). Riportare l'ordine in serigrafia.

## Net verso il resto della board

| Net | Direzione | Note |
|---|---|---|
| `Vmot` | alimentazione | linea attuatore, dopo il fusibile esterno; condivisa col pistone (9 A sommati: 7 A soglia + 2 A picco valvola): fusibile e connettore d'ingresso da dimensionare. **Nella netlist 2026-10-28 non ha sorgente** (carichi: Q6.S, Q8.S, R37, R44, D12, D14, D13, D16, D9, K3.14/22, U6.4, R26): probabile collegamento mancante verso P4.1 (vedi Punti aperti) |
| `OUT_VALVE_OPEN` | MCU → foglio | U12.4 = **GP0**, attivo alto: apre (rosso). Pin senza pull al reset; su un pin con weak pull-up il gate di Q7 salirebbe a ≈ 1,67 V e la valvola si muoverebbe al boot ([verifica](../../hardware/schematic/a8_verifica_stato_reset.md)) |
| `OUT_VALVE_CLOSE` | MCU → foglio | U12.5 = **GP1**, attivo alto: chiude (blu), stesso vincolo |
| `IN_VALVE_SENSE` | foglio → MCU | U16.5 (AIN1 dell'ADS1115 #2): 0,75 V/A (15 mΩ × G 50), 1,875 V a 2,5 A; clamp D15 e R48/C11 sul lato foglio |
| `+5V`, `GND` | alimentazione | `+5V` per U8 |

Interblocco rosso/blu e sequenza **solo software**: mai accesi insieme; pausa tra due comandi opposti. Fine corsa rilevata dal calo di corrente, con timeout.

## Distinta (designatori della netlist 2026-10-28)

| Rif. | Valore | Funzione |
|---|---|---|
| Q6 | P-MOSFET HXY DMP4065S-7-HXY (SOT-23) | high-side filo **rosso** (apre) |
| Q8 | idem | high-side filo **blu** (chiude) |
| Q7 | BSS138 | pilota il gate di Q6 |
| Q9 | BSS138 | pilota il gate di Q8 |
| R39 / R49 | 1 kΩ | serie GPIO → gate Q7 / Q9 |
| R40 / R51 | 47 kΩ | pull-down gate Q7 / Q9 (stato sicuro) |
| R38 / R46 | 2,2 kΩ | drain Q7 / Q9 → gate Q6 / Q8 |
| R37 / R44 | 10 kΩ | gate–source Q6 / Q8 (spento di default), sul `Vmot` |
| D12 / D14 | Zener 12 V BZT52C12S (SOD-323), **catodo (pin 1) su Vmot, anodo (pin 2) sul gate** | clamp V_GS di Q6 / Q8 |
| D13 / D16 | Schottky SS56 (SMA), **anodo (pin 2) a GND, catodo (pin 1) sull'uscita** | ricircolo del filo rosso / blu |
| R45, R47, R50 | 3 × 5 mΩ 2512 **in serie** = 15 mΩ | shunt (ritorno nero → R45 → R47 → R50 → GND) |
| R43 / R52 | 100 Ω | filtro ingresso U8: IN+ (lato nero) / IN− (lato GND) |
| C10 | 10 nF | filtro differenziale fra IN+ e IN− |
| U8 | INA180A2 (clone LX), G = 50, SOT-23-5, pinout A | amplificatore |
| C9 (non attribuibile per net: C2/C6/C9 sono tutti su +5V/GND) | 100 nF | disaccoppiamento VS (+5V) |
| R48 | 1 kΩ | serie uscita verso ADC |
| C11 | 100 nF | filtro uscita |
| D15 | Zener 3,3 V BZT52C3V3 (SOD-123), catodo sul nodo, anodo a GND | clamp ADC |
| LED6 / R41 | LED verde 0805 / 4,7 kΩ | indicatore uscita rossa (anodo sull'uscita, R verso GND) |
| LED7 / R42 | LED verde 0805 / 4,7 kΩ | indicatore uscita blu (una R per LED, nessun nodo comune) |
| CN5 | 3 poli 5,08 mm | valvola: 1 rosso, 2 blu, 3 nero |

Corrispondenza con i designatori precedenti: Q5→Q6, Q7→Q8, Q3→Q7, Q6→Q9, R15/R26→R39/R49, R14/R25→R40/R51, R24/R28→R38/R46, R23/R27→R37/R44, D10/D13→D12/D14, D9/D12→D13/D16, R16→R45+R47+R50, R21/R22→R43/R52, C4→C10, U5→U8, R20→R48, C5→C11, D11→D15, CN2→CN5, LED2/LED1→LED6/LED7, R17→R41/R42.

## Netlist (letta da `Hydronic System.tel`, 2026-10-28)

| Net | Pin collegati |
|---|---|
| `Vmot` | Q6.S(2), Q8.S(2), R37.2, R44.2, D12.K, D14.K; altri carichi: D9.1, K3.14, K3.22, R26.1, U6.4) |
| `GATE_Q6` ($3N26) | Q6.G(1), R37.1, R38.2, D12.A |
| `GATE_Q8` ($3N29) | Q8.G(1), R44.1, R46.2, D14.A |
| `DRN_Q7` ($3N25) | Q7.D(3), R38.1 |
| `DRN_Q9` ($3N30) | Q9.D(3), R46.1 |
| Rosso ($3N56) | Q6.D(3), CN5.1, D13.K, LED6.A |
| Blu ($3N53) | Q8.D(3), CN5.2, D16.K, LED7.A |
| Nero ($3N50) | CN5.3, R45.2, R43.2 |
| Shunt | R45.1–R47.2 ($3N69), R47.1–R50.2 ($3N68), R50.1 = GND |
| `GATE_Q7` ($3N20) | Q7.G(1), R39.2, R40.2 |
| `GATE_Q9` ($3N32) | Q9.G(1), R49.2, R51.2 |
| `OUT_VALVE_OPEN` | R39.1, U12.4 (GP0) |
| `OUT_VALVE_CLOSE` | R49.1, U12.5 (GP1) |
| `SENSE_P` ($3N63) | R43.1, C10.2, U8.3 (IN+) |
| `SENSE_N` ($3N65) | R52.1, C10.1, U8.4 (IN−) |
| `AMP_OUT` ($3N4) | U8.1, R48.1 |
| `IN_VALVE_SENSE` | R48.2, C11.2, D15.K, U16.5 |
| LED | LED6.K–R41.2 ($3N61), LED7.K–R42.1 ($3N60); R41.1 = GND, R42.2 = GND |
| `+5V` | U8.5 (VS) |
| `GND` | Q7.S, Q9.S, R40.1, R51.1, R50.1, R52.2, D13.A, D16.A, D15.A, C11.1, U8.2 |

## Dimensionamento (valori nominali, dati di listino per Q6/Q8; ricalcolato sulla netlist 2026-10-28)
- V_GS(on) = −Vmot × R37/(R37+R38) = −Vmot × 10 k/12,2 k: −9,8 V a 12 V, −8,2 V a 10 V, −11,8 V a 14,4 V (−12,0 V a 14,6 V, al limite della Zener); D12/D14 limitano a −12 V nei transitori. Corrente nel divisore ≈ 1 mA per canale acceso. **Invariato**.
- Spento: R40/R51 tengono Q7/Q9 chiusi → R37/R44 portano il gate al source → Q6/Q8 spenti (REQ-SW-002). GP0/GP1 senza pull al reset. **Invariato**.
- Marcia 0,5 A: Q6 ≈ 0,03 W. Stallo 2 A: ≈ 0,5 W, T_j ≈ 147 °C su rame minimo a 60 °C ambiente (R_θJA del Diodes): solo per stalli brevi o con rame ≥ 1 in² sotto Q6/Q8.
- Misura (**modificata**: 15 mΩ invece di 18 mΩ): 15 mΩ × G 50 = 0,75 V/A. 0,5 A → 0,375 V; 2 A → 1,5 V; 2,5 A → 1,875 V. Sotto 0,5 V di uscita (≈ 0,67 A) il guadagno non è garantito (zero in firmware): la corrente di marcia ricade in quella zona (già vero a 18 mΩ: 0,45 V). Il fondo scala della catena è quello dell'ADS1115 #2 (U16), non più i 2,45 V dell'ADC dell'ESP32: 1,875 V sta in ±2,048 V (margine 8 %), mentre i 2,25 V a 18 mΩ no; **il PGA va impostato a ±2,048 V o ±4,096 V in firmware (Assumed)**. Offset max ±150 µV (VS = 5 V) → ±10 mA. Shunt: 94 mW totali a 2,5 A (31 mW per resistore), tolleranza combinata ≈ 0,6 % se 1 % ciascuno. La corrente di ricircolo attraversa ancora lo shunt (anodo di D13/D16 a GND). LED: (Vmot − V_F)/4,7 kΩ ≈ 2 mA, non attraversano lo shunt.

## Punti aperti
- **Bloccante: `Vmot` senza sorgente nella netlist 2026-10-28.** Nessun connettore, fusibile o contatto la alimenta; P4.1 (connettore a 2 poli) è collegato solo alla bobina di K3 e a D8.K ($2N11), P2.1 è sul `+12V`. Correzione proposta: collegare P4.1 a `Vmot` (ingresso rail attuatori, a valle del fusibile/relè globale della scheda elettrica) oppure aggiungere un ingresso dedicato; così `SIG_ACT_RAIL` (R26 su Vmot) rileva davvero la presenza del rail.
- Cablaggio interno della valvola e stato del lato spento (le uscite spente sono tirate a GND solo da LED+4,7 kΩ).
- Fusibile e connettore d'ingresso su `Vmot` per 9 A sommati; **nessun TVS/protezione sul rail nella netlist idraulica**: V_DSS di Q6/Q8 è −40 V, la protezione dai transitori deve essere a monte (elettrica) o va aggiunta.
- Q6/Q8: V_GSS, R_θJA, SOA non letti dal PDF HXY; collaudo in ingresso. Footprint di Q6/Q8 (`SOT-23-3 … P1.83 … BR-1`) diverso da quello di Q7/Q9 (P0.95): verificare pad e pinout G-S-D sul datasheet HXY.
- Il P/N non è nella netlist: Q6/Q8 (HXY), Q7/Q9 (BSS138), U8 (INA180A2 LX), D-zener/Schottky (BZT52C12S, SS56) sono quelli di `components.md`, **non confermati dallo schematico**; shunt 5 mΩ 2512: P/N da registrare. Verifica di SS56 in SMA a 2 A.
- Filtro d'ingresso U8 con 2 × 100 Ω: effetto sul guadagno (impedenza d'ingresso di INA180A2) non verificato sul datasheet (stessa rete di pompa/pistone); la calibrazione a fondo scala lo assorbe.
- Layout: Kelvin R50.1/R52 → U8 e R45.2/R43 → U8; shunt vicino a CN5; rame sotto Q6/Q8.
