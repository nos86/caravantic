# A8 — Mappa pin, scheda idraulica (ESP32-C6-Zero)

Requisiti: REQ-SW-001, REQ-SW-002, REQ-EL-003, REQ-EL-004, REQ-EL-009 (IN-AUX2), REQ-EL-012 (relè telecamera), REQ-EL-013 (ingressi rail attuatori e switch di enabling), REQ-EL-010, REQ-EL-011 (pompa), REQ-IF-013 (CAN), REQ-IF-001, REQ-IF-002, REQ-IF-003, REQ-IF-004, REQ-IF-011. Pin del modulo, regole e fonti: [`../../hardware/schematic/a8_esp32_c6_zero_pinout.md`](../../hardware/schematic/a8_esp32_c6_zero_pinout.md). Stato di tutto: **Proposto / Assumed**.

**Rev. 2026-10-26 (2):** istruzioni dell'utente: (1) i 4 relè generici `DO1…DO4` (EL-005) passano alla scheda elettrica; (2) solo **pin perimetrali** (lato sinistro GP0…GP5, lato destro GP14…GP22 con TX/RX = GP16/17); i pin sul retro (GP6, GP7, GP23) solo se strettamente necessario; (3) 2 nuovi ingressi opto: presenza tensione sul rail degli attuatori e switch di enabling; (4) nuovo relè per l'alimentazione della telecamera (alimentazione presa dall'attuatore lineare).

**Rev. 2026-10-28:** istruzioni dell'utente: (1) **interfaccia CAN** sull'idraulica (REQ-IF-013, Open); (2) restano solo pin perimetrali. Aggiunti `OUT_PUMP_ENA`, `IN_PUMP_SENSE` (pompa, REQ-EL-010/011, non erano in mappa), `CAN_TX`, `CAN_RX`: 15 segnali diventano 18 su 15 pin perimetrali. **Riaperta la decisione "nessun expander"** (utente, 2026-10-28): un **expander I²C a 4 bit, TI PCA9536DGKR (LCSC C2649389, scelto dall'utente il 2026-10-28)**, per i segnali lenti.

**Rev. 2026-10-28 (2), dal foglio EasyEDA U7 dell'utente:** l'expander porta **2 ingressi e 2 uscite**: P0 `SIG_ENA_SW`, P1 `SIG_ACT_RAIL`, P2 `AUX_CMD` (uscita, **nuova, funzione da definire**), P3 `CAM_PWR_CMD` (uscita, esce da GP14). `SIG_AUX2` non compare più sul foglio (**Open**). Cade la regola "solo ingressi" della rev. precedente, con le condizioni di stato sicuro nel §1.

**Rev. 2026-10-28 (3), rilettura della netlist EasyEDA `Hydronic System.tel` (designatori nuovi):** U12 = ESP32-C6-Zero, U15 = PCA9536 (era U7 / U_EX1), U14 = TCAN1042HV (U_CAN), U16 = **ADS1115 (MSOP-10, 0x49)** (era "ADS1115 #2"), U13 = LSM6DSOX (era U23), U11 = MMC5983MA (era U22), U4 = INA219, U17 = buck TPS560430X (era U8), U10 = connettore DS18B20, U9 = connettore GPS. Tabella pin U12 e canali U16 nel §5. Esito: mappa nativa **conforme** salvo lo scambio GP14/GP15 (§5, da confermare sul simbolo) e il difetto sul pull-down di `AUX_CMD`/`CAM_PWR_CMD` (§4, ultimo punto).

## 1. Scelta strutturale: un expander I²C (PCA9536) per i segnali lenti

Senza expander i segnali sono 19–20 (15 + pompa ENA + CAN TX/RX + `AUX_CMD`, più `SIG_AUX2` se resta; `IN_PUMP_SENSE` va sull'ADS1115 #2 (U16), canale **A2** (U16.6, netlist 2026-10-28; era A3)) su 15 pin perimetrali. Un solo **PCA9536DGKR** (U7 sul foglio, U_EX1 nei documenti; VSSOP-8 3×3 mm, C2649389; dati in `components.md`, sezione U_EX1) a **0x41** (fisso) porta 4 segnali: IO0 `SIG_ENA_SW`, IO1 `SIG_ACT_RAIL`, IO2 `AUX_CMD`, IO3 `CAM_PWR_CMD`. Il PCA9536 **non ha pin RESET né INT** (nessun pin MCU, polling 10–50 ms).

**Condizioni di stato sicuro per le uscite sull'expander (REQ-SW-002, Assumed, da rispettare nel disegno dei piloti):**
1. **All'accensione i pin sono ingressi con pull-up debole a VCC (≈ 100 kΩ), quindi alti.** Il pull-down passivo sul gate/base del pilota di `CAM_PWR_CMD` e di `AUX_CMD` deve essere **≤ 4,7 kΩ** (≈ 0,15 V a 3,3 V); con 47 kΩ il nodo sale a ≈ 1 V e un BSS138 può condurre. In alternativa, stadio con comando attivo basso.
2. **Registro delle uscite (0x01) di default 1111 1111:** se il firmware configura il pin come uscita prima di scrivere 0, il pin va alto per un istante. Scrivere l'Output Port a 0 **prima** di impostare il registro di configurazione (0x03); da verificare l'ordine usato da ESPHome `pca9554` e da misurare con l'oscilloscopio.
3. **Nessun RESET:** con un reset della sola MCU, o a bus bloccato, le uscite restano nell'ultimo stato; solo togliendo l'alimentazione tornano ai valori iniziali. Per `CAM_PWR_CMD` (relè di alimentazione telecamera, non critico) è accettabile se l'utente lo conferma; per `AUX_CMD` dipende dalla funzione, ancora da definire.

## 2. Segnali (15)

| Net | N. | Direzione | Requisito |
|---|---|---|---|
| SDA, SCL (bus I²C unico: LSM6DSOX, MMC5983MA, INA219, ADS1115 #2 per valvola/pistone/grigie) | 2 | bus | IF-001, IF-003, EL-003/004, IF-011 |
| GPS TX, RX | 2 | UART | IF-002 |
| `OW` (DS18B20) | 1 | 1-Wire | IF-004 |
| `OUT_VALVE_OPEN`, `OUT_VALVE_CLOSE` | 2 | uscita | EL-003 |
| `OUT_LINEAR_MOTOR_DIR`, `OUT_LINEAR_MOTOR_ENA` | 2 | uscita | EL-004 (topologia Assumed) |
| `CAM_PWR_CMD` (relè alimentazione telecamera) | 1 | uscita, **su expander (IO3)** | EL-012 (**nuovo**) |
| `AUX_CMD` | 1 | uscita, **su expander (IO2)**; funzione **Open** | nessun REQ ancora |
| `CLEAN_TANK_CMD` (= `LVL_EN`) | 1 | uscita | IF-003 |
| `WASTE_TANK_CMD` (= `GRY_DRV`) | 1 | uscita | IF-011 |
| `SIG_AUX2` (uscita opto, attivo basso, pull-up a 3V3) | 1 | ingresso; **assente dal foglio U7: Open** (se resta, nativo su GP14) | EL-009 |
| `SIG_ACT_RAIL` (opto: tensione presente sul rail attuatori) | 1 | ingresso, **su expander (IO1)** | EL-013 (**nuovo**) |
| `SIG_ENA_SW` (= `SIG_EN_SW` nei documenti; opto: switch di enabling) | 1 | ingresso, **su expander (IO0)** | EL-013 (**nuovo**) |
| `OUT_PUMP_ENA` (TLP293 → gate Q7) | 1 | uscita, **pin sicuro** | EL-010 (**nuovo**, foglio `a9_pompa.md`) |
| `IN_PUMP_SENSE` | — | analogico, ADS1115 #2 (U16) canale A2 (da netlist 2026-10-28; era A3) | EL-011 (**nuovo**), nessun pin nativo |
| `CAN_TX`, `CAN_RX` (transceiver 3,3 V, da scegliere) | 2 | CAN (TWAI) | IF-013 (**nuovo**, Open) |

Usciti rispetto alla rev. precedente: `DO1…DO4` (4 uscite, → elettrica). **Pin nativi: 14 su 15** (+1 se `SIG_AUX2` resta; `IN_PUMP_SENSE` e i 4 segnali su expander non contano).

## 3. Assegnazione proposta

Regola (vedi [pinout §4](../../hardware/schematic/a8_esp32_c6_zero_pinout.md)): le uscite che devono restare spente al reset stanno sui pin senza pull al reset. Sul perimetro sono 8: GP0…GP5, GP14, GP15. **Le 8 uscite (con la pompa) occupano tutti gli 8 pin sicuri.** CAN_TX a riposo è alto (weak pull-up di GP21 = recessivo, innocuo); i log della ROM escono su GP16, non sui pin CAN.

| GPIO | Lato | Funzione | Note |
|---|---|---|---|
| GP0 | sinistro | `OUT_VALVE_OPEN` | sicuro; interblocco rosso/blu **solo software** (nessun interblocco hardware nella netlist 2026-10-28; entrambi accesi non causa corto) (EL-003) |
| GP1 | sinistro | `OUT_VALVE_CLOSE` | sicuro |
| GP2 | sinistro | `OUT_LINEAR_MOTOR_DIR` | sicuro; pull-down passivo sul gate |
| GP3 | sinistro | `OUT_LINEAR_MOTOR_ENA` | sicuro; pull-down passivo sul gate |
| GP4 | sinistro | `WASTE_TANK_CMD` (= `GRY_DRV`) | sicuro (MTMS: strapping solo SDIO, nessun effetto) |
| GP5 | sinistro | `CLEAN_TANK_CMD` (= `LVL_EN`) | sicuro (MTDI, idem). **Spostato da GP21:** sparisce la corrente di ≈ 3,5…5,5 mA nel sender al boot, R39 = 100 kΩ resta accettabile |
| GP14 | destro | **libero** (pin sicuro) | `CAM_PWR_CMD` è passato sull'expander; se `SIG_AUX2` resta, va qui (ingresso opto) |
| GP15 | destro | `OUT_PUMP_ENA` | **uscita**, sicuro; pull-down passivo sul gate; strapping JTAG ignorato con eFuse di fabbrica (verificare con `espefuse summary`) |
| GP16 (TX) | destro | GPS TX | uscita alta dopo il reset (idle UART); la ROM stampa i log di boot qui |
| GP17 (RX) | destro | GPS RX | |
| GP18 | destro | SDA | pull-up 2,2 kΩ esterno, 100 kHz iniziali |
| GP19 | destro | SCL | |
| GP20 | destro | `OW` (1-Wire) | pull-up esterno |
| GP21 | destro | `CAN_TX` | **verificato 2026-10-28** (datasheet ESP32-C6 v1.5, Tab. 2-10): priorità P2 (uso libero) per il TWAI via GPIO matrix; weak pull-up al reset = recessivo (TXD del transceiver ha anche un pull-up interno a VIO) |
| GP22 | destro | `CAN_RX` | **verificato 2026-10-28**: P2, TWAI via GPIO matrix; ingresso dal transceiver, nessuna restrizione di strapping/JTAG/USB |
| GP6, GP7, GP23 | retro | **liberi** (scorta) | GP7 sicuro, GP6 e GP23 con weak pull-up |
| GP8, GP9, GP12, GP13 | — | non usati | LED, BOOT, USB |

**Expander U7 (PCA9536, 0x41):** IO0 `SIG_ENA_SW` (ingresso), IO1 `SIG_ACT_RAIL` (ingresso), IO2 `AUX_CMD` (uscita), IO3 `CAM_PWR_CMD` (uscita). **Nessuna scorta sull'expander.**

**Bilancio:** 14 segnali nativi su 15 pin perimetrali (GP14 libero, pin sicuro), **nessun pin del retro usato**. **7 uscite native tutte su pin sicuri** (valvola, pistone, sonda grigie, eccitazione livello, pompa); le 2 uscite dell'expander non dipendono dai pin sicuri ma dalle condizioni del §1. Scorta di emergenza: GP6, GP7, GP23 sul retro.

## 4. Aperti

- **Telecamera (EL-012):** corrente della telecamera non nota (se ≤ 2 A: stadio IM06 + BSS138 come rev. 1). **Punto di presa dall'attuatore lineare non definito:** a monte del relè/MOSFET del pistone (rail sempre presente) o a valle (presente solo in manovra, con polarità invertita sui morsetti del motore, quindi inutilizzabile come alimentazione). Va chiarito prima di scegliere il relè.
- **Ingressi EL-013:** tensione e tipo dello switch di enabling (12 V commutato? contatto a massa?) non noti; si assume il circuito IN-AUX (EL-009, TLP293, jumper a saldare). Il rail attuatori è rumoroso (motore): il filtro deve reggere EL-008.
- Relazione fra `SIG_EN_SW`, `SIG_ACT_RAIL` e la logica di sicurezza non definita (lo switch abilita fisicamente il rail? il firmware deve rifiutare i comandi con rail assente?).
- **Scheda elettrica:** riceve 4 uscite (`DO1…DO4`) e ha già 16 segnali su 18 pin (2 riservati al relè globale): **non entrano** (20 > 18) senza expander o tagli. Da affrontare in una domanda separata.
- Schema Waveshare letto: nessun componente sui pin usati (vedi pinout §1.1); controllo con multimetro sul modulo reale consigliato.
- Verifica delle eFuse di fabbrica (`espefuse summary`): GP15 libero solo se `EFUSE_JTAG_SEL_ENABLE` = 0.
- I²C: bus unico con **5** dispositivi (LSM6DSOX 0x6A, MMC5983MA 0x30, INA219 0x40, **PCA9536 0x41**, ADS1115 0x49): nessuna sovrapposizione (verifica 2026-10-28). 0x41 era la prima riserva dell'INA219 (`a4`): restano 0x44 e 0x45. Partire a 100 kHz; capacità del bus da stimare.
- **Expander:** `SIG_ENA_SW` e `SIG_ACT_RAIL` toccano una logica di sicurezza ancora indefinita (punto sopra): se risultano critici vanno riportati su pin nativi (GP14 è libero). Con bus bloccato gli ingressi non si leggono: timeout e valore sicuro da definire in firmware. Footprint EasyEDA di U_EX1 non verificato; nota TI sul reset all'accensione (rampa di VCC fuori specifica) da tenere presente.
- **`AUX_CMD` (Open):** nome e funzione non definiti, nessun requisito; da definire (tipo di carico, corrente, stato sicuro, se può restare nell'ultimo stato a bus bloccato) e, se necessario, scrivere il requisito con la skill `hardware-requirements-engineer`. **`SIG_AUX2` (EL-009) assente dal foglio U7:** eliminato, rinominato in `AUX_CMD` o ancora da collocare? (se resta, GP14).
- **Foglio U7:** il bypass 100 nF vicino a VCC non è visibile nel ritaglio dello screenshot (da controllare sul foglio); nome `SIG_ENA_SW` (foglio) contro `SIG_EN_SW` (documenti): da allineare.
- **Pilota di `CAM_PWR_CMD`:** pull-down del gate ≤ 4,7 kΩ (vedi §1), non 47 kΩ.
- **Verifica netlist `Hydronic System.tel` (2026-10-28), uscite/ingressi ausiliari (macrosezione A3+ausiliari):**
  - **Mappatura attuale:** U15 (PCA9536, VSSOP-8): IO0 (pin 1) `SIG_ENA_SW`, IO1 (pin 2) `SIG_ACT_RAIL`, IO2 (pin 3) `AUX_CMD`, IO3 (pin 5) `CAM_PWR_CMD`, SCL/SDA pin 6/7, VCC pin 8 = +3V3, GND pin 4 ✓. `AUX_CMD` → R9 1 kΩ → gate Q1 (R10 pull-down) → K1 (CN1); `CAM_PWR_CMD` → R18 1 kΩ → gate Q3 (R21 pull-down) → K2 (CN3).
  - **DIFETTO (media): R10 e R21 sono 47 kΩ**, contro il vincolo ≤ 4,7 kΩ del §1 punto 1 (con il pull-up debole ≈ 100 kΩ dell'expander il gate sale a ≈ 1,0 V al reset/accensione). Per BSS138 (V_GS(th) 0,8–1,5 V, non riletto) il relè (bobina ≈ 9 mA) resterebbe aperto ma il LED può accendersi e a 0,8 V di soglia minima il margine è nullo. **Correzione proposta: R10 = R21 = 4,7 kΩ** (con R9/R18 = 1 kΩ il gate a livello alto vale 2,7 V: sufficiente per un carico da 9 mA; oppure R9/R18 = 330 Ω per 3,1 V). P/N di Q1/Q3 non nella netlist (footprint SOT-23 generico 1,9 mm): da confermare che siano BSS138.
  - **Ingressi opto U1/U5:** vedi `components.md`, sezione "Uscite e ingressi ausiliari (netlist 2026-10-28)". `SIG_ENA_SW` = switch fra +12V (CN2.2) e CN2.1, LED di U1 via R5 1 kΩ; `SIG_ACT_RAIL` = LED di U5 via R26 1 kΩ dal rail `Vmot` (R26.1 = Vmot, R26.2/U5.1 = nodo `$2N48`, interno): la rilevazione di presenza è corretta, ma `Vmot` nella netlist non ha sorgente (vedi `a2_valvola.md`). Uscite opto con pull-up 12 kΩ (R1, R25) a +3V3, **attive basse**.
  - **Canali ADS1115 U16 (0x49) attuali:** A0 `IN_LINEAR_MOTOR_SENSE`, A1 `IN_VALVE_SENSE`, A2 `IN_PUMP_SENSE`, **A3 `WASTE_TANK_SENSE`** (le righe sopra che dicono "pompa su A3" sono superate).
- **CAN (IF-013, Open):** nessun requisito oltre lo scheletro: bus (veicolo, Renogy, altro), velocità, solo ascolto sì/no, terminazione, protezione sul bus e transceiver da definire. **Verificato 2026-10-28:** il C6 ha **2 controller TWAI** (datasheet v1.5, §1) e ESPHome `esp32_can` lo supporta (pagina ESPHome); `tx_pin` e `rx_pin` obbligatori, modo `NORMAL` (con ACK). **Transceiver scelto dall'utente: TI TCAN1042HVDRQ1 (C485807), vedi `components.md` U_CAN**: alimentato dal +5 V, VIO a 3V3 (min 3,0 V), **STB legato a GND** (flottante = standby), nessun pin MCU in più.
- `IN_PUMP_SENSE` su ADS1115 #2 (U16) canale **A2** (netlist 2026-10-28: A0 pistone, A1 valvola, A2 pompa, A3 `WASTE_TANK_SENSE`).
- Il magnetometro e il suo cavo vanno lontano dai relè (telecamera) e dal motore: vincoli di layout in a7.
- Il LED WS2812 su GP8 resta inutilizzato.
- Uscite al reset: i pull-down passivi sui gate sono comunque obbligatori (REQ-SW-002).
- **DIFETTO (rilettura netlist 2026-10-28, gravità media):** il pilota di `AUX_CMD` (U15.3 → R9 1 kΩ → gate Q1, **R10 47 kΩ** a GND) e quello di `CAM_PWR_CMD` (U15.5 → R18 1 kΩ → gate Q3, **R21 47 kΩ** a GND) violano la condizione 1 del §1 (pull-down ≤ 4,7 kΩ): con il pull-up debole del PCA9536 (≈ 100 kΩ tip.) il gate si ferma a 3,3 × 47/(100 + 1 + 47) ≈ **1,05 V** (≈ 1,6 V se il pull-up fosse 50 kΩ) fino alla prima scrittura del firmware, valore nell'intorno della soglia di un MOSFET logico da SOT-23 (soglia non verificata: il P/N di Q1/Q3 non è nella netlist). **Correzione proposta:** R10 e R21 → 4,7 kΩ (gate ≈ 0,15 V a riposo; con uscita alta il gate sta a ≈ 2,7 V attraverso R9 1 kΩ, sufficiente per un carico di 15 mA come la bobina IM06; se serve più pilotaggio ridurre R9 a 100 Ω). Non modificato nello schematico (non è possibile qui).

## 5. Rilettura della netlist (2026-10-28): pin di U12 e canali di U16

**U12 (COMM-SMD 18 pin).** La numerazione dei pin del simbolo non è documentata nella netlist; l'ordine seguente è ricavato da coerenza (pin 4…9 = GP0…GP5 come in §3; pin 10…18 in ordine inverso rispetto al pinout Waveshare, confermato da CAN_RX/CAN_TX, GPS e I²C). **Da confermare sul simbolo/libreria.**

| Pin U12 | GPIO | Net | Esito vs §3 |
|---|---|---|---|
| 1 / 2 / 3 | 5V / GND / 3V3 | `+5V` (dietro D17) / GND / `+3V3` (uscita LDO del modulo) | conforme |
| 4, 5 | GP0, GP1 | `OUT_VALVE_OPEN`, `OUT_VALVE_CLOSE` | conforme |
| 6, 7 | GP2, GP3 | `OUT_LINEAR_MOTOR_DIR`, `OUT_LINEAR_MOTOR_ENA` | conforme |
| 8, 9 | GP4, GP5 | `WASTE_TANK_CMD`, `CLEAN_TANK_CMD` | conforme |
| 10 | GP22 | `CAN_RX` (U14.4, TP4) | conforme |
| 11 | GP21 | `CAN_TX` (U14.1, TP3) | conforme |
| 12 | GP20 | `ONEWIRE` (R53 4,7 kΩ a 3V3, U10.2) | conforme |
| 13 / 14 | GP19 / GP18 | `SCL` / `SDA` (pull-up R55/R54 **2,2 kΩ**, TP6/TP5) | conforme |
| 15 | **GP15** | solo TP1 (libero) | **scambio** |
| 16 | **GP14** | `OUT_PUMP_ENA` (R13 → TLP293) | **scambio**: la mappa aveva GP15 = pompa e GP14 libero |
| 17 / 18 | RX / TX | GPS (U9.3 / U9.2) | conforme |

Se la numerazione ricavata è giusta, la pompa sta su **GP14** (pin sicuro, senza pull al reset e **senza il vincolo di strapping JTAG di GP15**: è un miglioramento) e GP15 resta libero con TP1. Aggiornare `a9_pompa.md`, `components.md` e firmware di conseguenza solo dopo la conferma. Nessun pin di strapping/USB/retro usato; tutte le uscite native restano su pin senza pull al reset.

**U16 = ADS1115 (TI, MSOP-10 "DGS")**, non un monitor INA3221 né un INA a più canali: pinout 1 ADDR, 2 ALERT/RDY, 3 GND, 4…7 AIN0…AIN3, 8 VDD, 9 SDA, 10 SCL (TI SBAS444E, dicembre 2024, Fig. 4-2 e Tab. 4-1, letto sul PDF). Misura le uscite dei tre INA180 (U3 pompa, U7 pistone, U8 valvola, a 5 V) più la sonda grigie; gli INA180 **restano**.

| Pin U16 | Canale | Net | Filtro / clamp |
|---|---|---|---|
| 1 ADDR | → VDD (`+3V3`) | indirizzo **0x49** (Tab. 7-2: ADDR = VDD → 1001001b) | conforme a a8 |
| 2 ALERT/RDY | non collegato | open-drain, non usato (polling) | ok |
| 4 | AIN0 | `IN_LINEAR_MOTOR_SENSE` (uscita U7) | R35 1 kΩ serie, C8 100 nF, D11 (SOD-123) |
| 5 | AIN1 | `IN_VALVE_SENSE` (uscita U8) | R48 1 kΩ, C11 100 nF, D15 |
| 6 | AIN2 | `IN_PUMP_SENSE` (uscita U3) | R17 1 kΩ, C4 100 nF, D6 |
| 7 | AIN3 | `WASTE_TANK_SENSE` (sonda grigie) | C1 100 nF, BAV99-like D1 verso 3V3/GND |

**Cambia rispetto alla mappa precedente:** `IN_PUMP_SENSE` è su **AIN2** (non A3) e A3 è la sonda grigie. Ordine ESPHome: A0 pistone, A1 valvola, A2 pompa, A3 grigie, tutti single-ended vs GND. Verifiche: (1) l'ingresso non deve superare VDD + 0,3 V (abs max, §5.1): le uscite degli INA180 a 5 V possono arrivare a ≈ 4,4 V, quindi **D6, D11, D15 devono essere Zener ≤ 3,3 V** (SOD-123 con catodo sul segnale; **valore non presente nella netlist**; con Zener a 3,3 V la tensione sale fino a ≈ 3,4…3,5 V, a ridosso di VDD + 0,3 V: il datasheet avverte che un ingresso in sovratensione può disturbare gli altri canali; accettabile perché il fondo scala utile è ≤ 2,5 V). (2) Il fondo scala utile va tenuto sotto la tensione di ginocchio dello Zener (perdita): ≤ 2,5 V (pompa a 9,8 A = 2,45 V con G = 50, 5 mΩ) è coerente con EL-011 ed è anche la soglia originale dell'ADC del S3. (3) Impedenza d'ingresso a FSR ±4,096 V: modo comune 6 MΩ, differenziale 15 MΩ (Tab. 5.5): l'errore di partizione con R = 1 kΩ è < 0,02 %. (4) Risoluzione a FSR ±4,096 V: 125 µV/LSB ⇒ 0,5 mA/LSB sul canale pompa (0,25 V/A), ampiamente sotto i 100 mA di EL-011; il vincolo di misura passa dall'ADC alla catena INA180 (offset INA180 ≤ 150 µV riferito all'ingresso ⇒ ≈ 30 mA su uno shunt da 5 mΩ, da togliere con lo zero in calibrazione; vedi a10 §5). (5) Filtro RC 1 kΩ/100 nF = 1,6 kHz: più veloce del campionamento (default 128 SPS), non è un anti-alias vero, ma il blanking di 200 ms (EL-004) non ne risente. (6) Perdita del bus I²C = nessuna misura di corrente (rischio già accettato, `docs/frd.md` 2026-10-23).
