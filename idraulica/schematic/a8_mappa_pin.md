# A8 — Mappa pin, scheda idraulica (ESP32-C6-Zero)

Requisiti: REQ-SW-001, REQ-SW-002, REQ-EL-003, REQ-EL-004, REQ-EL-009 (IN-AUX2), REQ-EL-012 (relè telecamera), REQ-EL-013 (ingressi rail attuatori e switch di enabling), REQ-EL-010, REQ-EL-011 (pompa), REQ-IF-013 (CAN), REQ-IF-001, REQ-IF-002, REQ-IF-003, REQ-IF-004, REQ-IF-011. Pin del modulo, regole e fonti: [`../../hardware/schematic/a8_esp32_c6_zero_pinout.md`](../../hardware/schematic/a8_esp32_c6_zero_pinout.md). Stato di tutto: **Proposto / Assumed**.

**Rev. 2026-10-26 (2):** istruzioni dell'utente: (1) i 4 relè generici `DO1…DO4` (EL-005) passano alla scheda elettrica; (2) solo **pin perimetrali** (lato sinistro GP0…GP5, lato destro GP14…GP22 con TX/RX = GP16/17); i pin sul retro (GP6, GP7, GP23) solo se strettamente necessario; (3) 2 nuovi ingressi opto: presenza tensione sul rail degli attuatori e switch di enabling; (4) nuovo relè per l'alimentazione della telecamera (alimentazione presa dall'attuatore lineare).

**Rev. 2026-10-28:** istruzioni dell'utente: (1) **interfaccia CAN** sull'idraulica (REQ-IF-013, Open); (2) restano solo pin perimetrali. Aggiunti `OUT_PUMP_ENA`, `IN_PUMP_SENSE` (pompa, REQ-EL-010/011, non erano in mappa), `CAN_TX`, `CAN_RX`: 15 segnali diventano 18 su 15 pin perimetrali. **Riaperta la decisione "nessun expander"** (utente, 2026-10-28): un **expander I²C a 4 bit, TI PCA9536DGKR (LCSC C2649389, scelto dall'utente il 2026-10-28)**, per i segnali lenti.

**Rev. 2026-10-28 (2), dal foglio EasyEDA U7 dell'utente:** l'expander porta **2 ingressi e 2 uscite**: P0 `SIG_ENA_SW`, P1 `SIG_ACT_RAIL`, P2 `AUX_CMD` (uscita, **nuova, funzione da definire**), P3 `CAM_PWR_CMD` (uscita, esce da GP14). `SIG_AUX2` non compare più sul foglio (**Open**). Cade la regola "solo ingressi" della rev. precedente, con le condizioni di stato sicuro nel §1.

## 1. Scelta strutturale: un expander I²C (PCA9536) per i segnali lenti

Senza expander i segnali sono 19–20 (15 + pompa ENA + CAN TX/RX + `AUX_CMD`, più `SIG_AUX2` se resta; `IN_PUMP_SENSE` va sull'ADS1115 #2, canale A3, Assumed) su 15 pin perimetrali. Un solo **PCA9536DGKR** (U7 sul foglio, U_EX1 nei documenti; VSSOP-8 3×3 mm, C2649389; dati in `components.md`, sezione U_EX1) a **0x41** (fisso) porta 4 segnali: IO0 `SIG_ENA_SW`, IO1 `SIG_ACT_RAIL`, IO2 `AUX_CMD`, IO3 `CAM_PWR_CMD`. Il PCA9536 **non ha pin RESET né INT** (nessun pin MCU, polling 10–50 ms).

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
| `IN_PUMP_SENSE` | — | analogico, ADS1115 #2 canale A3 (Assumed) | EL-011 (**nuovo**), nessun pin nativo |
| `CAN_TX`, `CAN_RX` (transceiver 3,3 V, da scegliere) | 2 | CAN (TWAI) | IF-013 (**nuovo**, Open) |

Usciti rispetto alla rev. precedente: `DO1…DO4` (4 uscite, → elettrica). **Pin nativi: 14 su 15** (+1 se `SIG_AUX2` resta; `IN_PUMP_SENSE` e i 4 segnali su expander non contano).

## 3. Assegnazione proposta

Regola (vedi [pinout §4](../../hardware/schematic/a8_esp32_c6_zero_pinout.md)): le uscite che devono restare spente al reset stanno sui pin senza pull al reset. Sul perimetro sono 8: GP0…GP5, GP14, GP15. **Le 8 uscite (con la pompa) occupano tutti gli 8 pin sicuri.** CAN_TX a riposo è alto (weak pull-up di GP21 = recessivo, innocuo); i log della ROM escono su GP16, non sui pin CAN.

| GPIO | Lato | Funzione | Note |
|---|---|---|---|
| GP0 | sinistro | `OUT_VALVE_OPEN` | sicuro; interblocco hardware con CLOSE (EL-003) |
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
- **CAN (IF-013, Open):** nessun requisito oltre lo scheletro: bus (veicolo, Renogy, altro), velocità, solo ascolto sì/no, terminazione, protezione sul bus e transceiver da definire. **Verificato 2026-10-28:** il C6 ha **2 controller TWAI** (datasheet v1.5, §1) e ESPHome `esp32_can` lo supporta (pagina ESPHome); `tx_pin` e `rx_pin` obbligatori, modo `NORMAL` (con ACK). **Transceiver scelto dall'utente: TI TCAN1042HVDRQ1 (C485807), vedi `components.md` U_CAN**: alimentato dal +5 V, VIO a 3V3 (min 3,0 V), **STB legato a GND** (flottante = standby), nessun pin MCU in più.
- `IN_PUMP_SENSE` su ADS1115 #2 canale A3: assunto libero (a8 dice valvola/pistone/grigie sugli altri tre).
- Il magnetometro e il suo cavo vanno lontano dai relè (telecamera) e dal motore: vincoli di layout in a7.
- Il LED WS2812 su GP8 resta inutilizzato.
- Uscite al reset: i pull-down passivi sui gate sono comunque obbligatori (REQ-SW-002).
