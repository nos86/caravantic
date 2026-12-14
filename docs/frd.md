# Caravantic Board rev. 2 — Functional Requirements (comune)

Status: **Draft**
Last updated: 2026-12-14

## 1. Contesto e scopo

Sistema di bordo su **due schede** (vedi §1.1) installato nel camper (Ducato X244 2005, 2.3 JTD), alimentata dalla batteria servizi LFP 12 V, integrata in Home Assistant via Zigbee (ESPHome su Waveshare ESP32-C6-Zero, un modulo per scheda; Wi-Fi per OTA, REQ-SW-001). Raccoglie: assetto e posizione, stato serbatoio acque chiare e attuazione degli scarichi, misure energetiche (2 shunt, meter AC SDM120), stato cellula/cabina, stato/comando inverter. È master di un bus RS485 su cui possono aggiungersi slave futuri.

**A monte:** batteria servizi 12 V, linea +12 V cabina, sensori serbatoio, shunt, inverter Renogy R-INVT-PUH1-201235-IT e suo comando remoto, SDM120.
**A valle:** Home Assistant; comando remoto in cabina.

**Fuori scopo:** rete multi-nodo CANopen della rev. 1; interfaccia diagnostica motore (delegata a uno slave futuro sul bus RS485, vedi REQ-IF-006); certificazioni CE/E-mark; gestione batteria/ricarica.

## 1.1 Divisione in due PCB (decisione utente, 2026-10-26)

Il progetto è diviso in **due schede** (Confirmed). Specifiche e dettagli di implementazione sono nelle cartelle di scheda; qui restano contesto, requisiti trasversali, punti aperti comuni, riuso dalla rev. 1 e storico.

| Scheda | Cartella | Perimetro | REQ assegnati (Assumed) |
|---|---|---|---|
| Idraulica | [`board-h2o/`](../board-h2o/) | acque chiare, acque grigie, pompa, motori | requisiti rinumerati `H2O-*` in [`board-h2o/requirements/`](../board-h2o/requirements/README.md) (ex EL-003, EL-004, EL-010…016, IF-001…004, IF-009, IF-011, IF-013; corrispondenza nell'indice). EL-005 → elettrica |
| Elettrica | [`board-thunder/`](../board-thunder/frd.md) | shunt, inverter, relè globale | IF-005, IF-007, IF-008, IF-010, EL-006, EL-008, EL-009 |

**Assegnati il 2026-10-26 (Confirmed):** IF-001 (IMU/magnetometro) e IF-002 (GPS) → idraulica; IF-010 (RS485, Assumed) → elettrica. **Replicati su entrambe:** EL-001, EL-002. **Non ancora assegnati:** EL-007 e ENV-001 (valgono per entrambe). Ingressi: EL-006/008/009 → elettrica (IN-AUX2 sull'idraulica, **non realizzato** nella rev. 1: il segnale è diventato l'uscita EL-016). Rimosso: IF-012. Cambiato: SW-001 (ESP32-C6-Zero, Zigbee). Mappe pin di scheda: idraulica in [`board-h2o/requirements/05-controller-comms-aux-io.md`](../board-h2o/requirements/05-controller-comms-aux-io.md) (rev. 1 realizzata), elettrica in `board-thunder/schematic/a8_mappa_pin.md` e `a1_ingressi.md`; `hardware/schematic/a8_mappa_pin.md` è superata (OPEN-17).

## 2. Requisiti

Stato: Confirmed = dichiarato dall'utente · Assumed = ipotesi da confermare · Open = non risolto.

### 2.1 Elettrici

**REQ-EL-001** (Must, Assumed) — **Valido per ciascuna scheda, con catene d'ingresso indipendenti (Confirmed, utente 2026-10-26)**. Alimentazione da batteria servizi LFP: operativo **12–14,6 V** continuo (minimo alzato da 10 V il 2026-10-18: sotto 12 V la LFP è scarica, scelta dell'utente), sopravvivenza a inversione di polarità e a 16 V continui.
*Rationale:* ripreso da rev. 1 e FRD positioning board. *Acceptance:* funzionamento a 10,0 V e 14,6 V; −16 V per 5 min senza danno.

**REQ-EL-002** (Must, Assumed) — **Replicato su ciascuna scheda** (fusibile e connettore propri; masse unite in un solo punto a stella, come IF-005; Confirmed 2026-10-26). Catena di ingresso con rating ≥ 40 V e clamp TVS con V_C < rating del regolatore, impedenza serie conteggiata.
*Rationale:* bus condiviso con inverter 2000 W e caricabatterie. Riuso diretto della catena d'ingresso della rev. 1 (storia git).

**REQ-EL-007** (Should, Open) — Consumo a riposo: da definire. La board resta alimentata a camper fermo? (OPEN-08)

### 2.2 Interfaccia / protocollo

**REQ-IF-006** (Won't, Confirmed) — Interfaccia diagnostica motore **non sulla board**: delegata a uno slave futuro sul bus RS485 (REQ-IF-010). Nota per lo slave: sul 2.3 JTD 2005 la diagnosi risulta K-line KWP2000, non CAN ([Klavkarr](https://www.klavkarr.com/compatible/fiat-ducatoii-243/244/245/247-17000121), fonte commerciale; [fiatforum](https://www.fiatforum.com/threads/problems-with-obd2-data-on-x244.511426), forum).

**REQ-IF-012** (Won't, Confirmed) — Ethernet verso lo switch di bordo: **rimosso il 2026-10-26** (decisione utente). Con ESP32-C6 (Zigbee primario, Wi-Fi per OTA/fallback, REQ-SW-001) il collegamento cablato non serve; si eliminano controller SPI, magnetica e connettore RJ45. Il testo precedente è nel commit `9b410f6`.

### 2.3 Ambientali

**REQ-ENV-001** (Should, Assumed) — −10…+60 °C, vibrazione veicolare, condensa possibile (da FRD positioning board).

### 2.4 Software / firmware

**REQ-SW-001** (Must, Confirmed) — Integrazione con Home Assistant via ESPHome, **un MCU per scheda** (idraulica ed elettrica), modulo **Waveshare ESP32-C6-Zero** (ESP32-C6FH4 (4 MB: schema e wiki Waveshare; la pagina prodotto dice FH8/8 MB, in contrasto con lo schema), 22 GPIO, LDO onboard ME6217C33M5G 800 mA; Confirmed, utente 2026-10-26; sostituisce l'ESP32-S3-Tiny). **Zigbee primario** (end device), **Wi-Fi per aggiornamento firmware** e come ripiego se Zigbee non copre un'entità (Confirmed, utente 2026-10-26). Le due schede **non hanno un link diretto**: il coordinamento avviene in Home Assistant.
*Verifica documentazione ESPHome (2026-10-26, [esphome.io/components/zigbee](https://esphome.io/components/zigbee/), fonte primaria; scheda: [pagina Waveshare](https://www.waveshare.com/esp32-c6-zero.htm), pinout solo in immagine, non letto):* su ESP32 con 802.15.4 (C6, H2) sono esposti **binary_sensor, sensor, switch (cluster on_off) e number**; non luce, cover o output. Wi-Fi station + Zigbee **end device** funziona, con **router** è instabile; AP + Zigbee non supportato; solo profilo Home Automation; serve coordinatore ZHA o Zigbee2MQTT; ogni modifica di configurazione può richiedere di rimuovere e riaggiungere il dispositivo; la pagina avverte che l'H2 appare più affidabile del C6 e che alcune schede C6 funzionano solo vicino al coordinatore. L'OTA via Zigbee non è documentata: l'OTA resta su Wi-Fi.
*Rischi (Assumed):* (a) portata Zigbee in un abitacolo metallico: prova al banco con il coordinatore reale; (b) il Wi-Fi resta acceso per l'OTA, quindi nessun uso come router Zigbee; (c) comandi critici (valvola, pistone) via switch Zigbee: latenza e perdita di pacchetto, stato sicuro di REQ-SW-002 invariato; (d) 22 GPIO nominali; letti sul datasheet Espressif v1.5 (2026-10-26): strapping GP4/5/15 senza effetto con le eFuse di fabbrica, **GP6 e GP16…GP23 hanno un weak pull-up (≈ 45 kΩ) al reset/boot**, quindi solo 9 pin (GP0–5, 7, 14, 15) sono sicuri per le uscite (REQ-SW-002); mappe pin per scheda in `board-h2o/requirements/05-controller-comms-aux-io.md` e `board-thunder/schematic/a8_mappa_pin.md`; (e) due UART (UART0/UART1) più LP UART e ADC a 7 canali dal datasheet: una UART per scheda; (f) il driver IMU ESPHome nativo (IF-001) non cambia.
*Acceptance:* [B] entità visibili in HA via Zigbee dopo l'accoppiamento; [B] comando di uno switch Zigbee eseguito entro 1 s (soglia Assumed); [B] OTA via Wi-Fi riuscito con il nodo accoppiato; [B] il nodo resta accoppiato dopo il riavvio del coordinatore.

**REQ-SW-002** (Must, Assumed) — Stato sicuro: al reset/brown-out valvola e pistone fermi, relè diseccitato, per sole reti passive (pull-down). Riuso del principio rev. 1.

## 3. Punti aperti

| ID | Domanda | Requisiti |
|---|---|---|
| ~~OPEN-01~~ | Chiuso 2026-10-05: diagnosi motore delegata a slave RS485 | IF-006 |
| ~~OPEN-03~~ | Chiuso: sender resistivo 0–190 Ω | IF-003 |
| OPEN-08 | Board sempre alimentata o con wake da 12 V cabina? Budget a riposo | EL-007 |
| ~~OPEN-09~~ | Chiuso: ESP32-S3-Tiny, poi sostituito da ESP32-C6-Zero (SW-001, 2026-10-26) | SW-001 |
| ~~OPEN-10~~ | Chiuso 2026-10-22: assetto ≤ 1°, heading ≤ 5° | IF-001 |
| OPEN-11 | Corrente da erogare agli slave RS485 su +12 V | IF-010 |
| ~~OPEN-16~~ | Chiuso 2026-10-26: Ethernet rimosso (IF-012 Won't). Mappa pin ed expander da rifare per scheda su ESP32-C6-Zero (vedi OPEN-17) | IF-012 |
| OPEN-17 | **[Ridotto 2026-10-26]** Decisi: un ESP32-C6-Zero per scheda, Zigbee primario/Wi-Fi OTA, nessun link diretto, alimentazioni indipendenti, IMU+GPS sull'idraulica, RS485 e IN-CAB/IN-CEL/IN-AUX1 sull'elettrica, IN-AUX2 sull'idraulica (non realizzato nella rev. 1, vedi §1.1). Restano: EL-007 (consumo a riposo, per scheda); massa e cavo di alimentazione fra le schede; mappa pin dell'idraulica **realizzata nella rev. 1** (con expander PCA9536) in `board-h2o/requirements/05-controller-comms-aux-io.md`; mappa dell'elettrica **proposta il 2026-10-26** in `board-thunder/schematic/a8_mappa_pin.md` (senza expander I²C, da confermare; strapping GP4/5/15 **chiusi sul datasheet v1.5 il 2026-10-26**: liberi come I/O; nuova regola: uscite di sicurezza solo sui 9 pin senza pull al reset, vedi `hardware/schematic/a8_esp32_c6_zero_pinout.md` §4; restano variante Zero vs Zero-B, FH4 vs FH8, schema Waveshare non letto, eFuse di fabbrica) | EL-007 |

_I punti aperti specifici di scheda sono nei next step di `board-h2o/requirements/` e in `board-thunder/frd.md`._

## 4. Registro assunzioni


## 5. Riuso dalla rev. 1

L'archivio della rev. 1 (`old/`) è stato rimosso il 2026-12-11: resta consultabile nella storia git (commit precedenti a quella data). Le parti riusate sono già integrate nei requisiti delle schede.

## 7. Storico revisioni

| Data | Modifica | Motivo |
|---|---|---|
| 2026-10-05 | Prima bozza rev. 2; rev. 1 archiviata in `old/` | Ridefinizione obiettivi |
| 2026-10-05 | Inverter: segnali discreti (fonti forum), relè trasparente a riposo; shunt ±200 A, massa lato batteria | Risposte utente + ricerca |
| 2026-10-05 | Motore delegato a slave RS485; inverter, sender 0–190 Ω, shunt low-side, ESP32-S3-Tiny | Risposte utente |
| 2026-10-05 | EL-006 dettagliato (sorgenti, opto obbligatorio, ≤ 100 ms); nuovo EL-008 sui transitori degli ingressi; OPEN-12 | Avvio schematico, sezione ingressi digitali |
| 2026-10-08 | EL-006: opto PC817 → TLP293 GB; circuito ingressi semplificato (senza generatore di corrente), simulata anche la variante non GB | Richiesta utente |
| 2026-10-08 | EL-006: rimosso lo strobe; assorbimento IN-CEL a cellula attiva ≈ 1 mA accettato (era ≤ 0,1 mA Assumed) | Decisione utente |
| 2026-10-08 | EL-006: IN-CAB dalla radio, cavo 0,5 mm². EL-008: R1 in 0805, rischio load dump accettato. Topologia senza D1 in serie | Decisione utente |
| 2026-10-14 | EL-003/004: modelli valvola e pistone indicati, misura di corrente Confirmed. EL-005: 4 relè generici N.O.; nuovo OPEN-13 | Decisione utente |
| 2026-10-14 | OPEN-04 riformulato: nessun dato di corrente verificabile da fonti; serve misura sulle unità reali | Verifica datasheet-verifier |
| 2026-10-15 | Nuovo IF-011 (ingresso sonda grigie) e OPEN-14: nessuna specifica elettrica pubblicata da CBE, serve misura | Richiesta utente |
| 2026-10-15 | EL-004: soglia di lavoro massima 7 A (spegnimento firmware, 200 ms); interlock relè/MOSFET solo software; fusibile esterno | Decisione utente |
| 2026-10-15 | Nuovo EL-009: 2 ingressi opto di riserva IN-AUX1/2 configurabili con jumper a saldare (attivo a 12 V / attivo a massa); EL-008 esteso | Richiesta utente |
| 2026-10-15 | EL-009: schema IN-AUX1/2 disegnato sul foglio (designatori R29/R30, U6/U7, H1–H4); documentazione allineata, modo L non simulato | Richiesta utente |
| 2026-10-15 | IF-003/IF-004: interfaccia serbatoio chiare (a4); sensore temperatura = DS18B20 (OPEN-05 ridotto a scopo/cavo/VDD); nuovo OPEN-15 | Richiesta utente |
| 2026-10-15 | IF-004: VDD del DS18B20 diretto al 3V3, rischio di retroalimentazione accettato | Decisione utente |
| 2026-10-17 | IF-003: eccitazione del livello da partitore a generatore di corrente + offset Rb opzionale (a4 sez. A) | Decisione utente |
| 2026-10-17 | IF-003: dal generatore a diodi di base allo specchio PNP (deriva ±15 % → ±2 % simulata, `board-h2o/sim/a4_livello`) | Esito della simulazione; approvato dall'utente |
| 2026-10-17 | IF-003: coppia PNP DMMT3906W e GPIO ESP32-S3 verificati su datasheet letti direttamente (a4, components.md) | Verifica componenti |
| 2026-10-17 | IF-003: dallo specchio PNP alla misura ratiometrica con INA219 (R_exc 300 Ω, Rsh 3,9 Ω); ADC1 libero; rete di clamp eliminata (scostamento da confermare) | Decisione utente |
| 2026-10-17 | IF-003: accettata l'assenza della rete di clamp sul nodo del livello (tenuta a 24 V per il rating INA219) | Decisione utente |
| 2026-10-18 | IF-007: LED del remote proxati dalla board (relè K_LED + opto), comando +12 V/VIN invariato; spec in a6 | Decisione utente |
| 2026-10-17 | IF-007: piedinatura RJ45 dal costruttore Renogy (3 = +12 V, 5 = VIN, 4 = verde, 7 = rosso, 2 = GND); OPEN-02 riaperto con le sole misure residue; spec in a6 | Dato del costruttore (Assumed) |
| 2026-10-18 | IF-007: lettura di +12 V, LED e interruttore remote con TLP293; LED del remote alimentati dalla 3V3 della board con presa in carico a relè (3 IM06) | Decisione utente |
| 2026-10-18 | EL-001: minimo operativo 10 V → 12 V (resta Assumed). Verificare le sezioni che usano 10 V (opto EL-006, regolatori, valvola/pistone OPEN-04, caratteristiche del regolatore) | Decisione utente |
| 2026-10-22 | IF-001: schema U22 (MMC5983MA, C16/C17/C20) letto sull'immagine: conforme alla specifica a7; C16 100 nF invece di 1 µF accettato | Revisione schema |
| 2026-10-22 | IF-001: IMU LSM6DSO → LSM6DSOX (U23), stessi dati sul datasheet DS12814; nello schema SA0 (pin 1) risulta scollegato, da collegare a GND; LCSC e `datasheet-verifier` da fare | Decisione utente |
| 2026-10-22 | IF-001: magnetometro sulla scheda principale in un angolo lontano dai relè; vincoli di layout nel foglio a7 (distanze Assumed) | Decisione utente |
| 2026-10-22 | IF-001: congelati LSM6DSO (IMU) e MMC5983MA (magnetometro), datasheet letti sui PDF; foglio a7 scritto come specifica (EasyEDA non raggiungibile); aperti: posizione del magnetometro, rampa 3V3, pull-up e capacità del bus | Decisione utente; verifica componenti |
| 2026-10-22 | IF-001: precisione assetto ≤ 1° e heading ≤ 5°, driver ESPHome nativo obbligatorio, magnetometro mantenuto; OPEN-10 chiuso. IF-002: GPS esterno su connettore 4 poli 2,5 mm | Decisione utente |
| 2026-10-22 | Nuovo IF-012 (Ethernet verso switch a bordo, Should, Assumed) e OPEN-16; motivo: evitare disconnessioni Wi-Fi. Nessun componente scelto | Richiesta utente |
| 2026-10-22 | Mappa pin nativi/expander (a8): 19 nativi + 21 linee su expander (2×16 bit); LED di bordo del Tiny su IO38 (non IO14) secondo lo schematico Waveshare | Richiesta utente; pinout dal costruttore |
| 2026-10-22 | IF-012: rilassato il vincolo di arresto motori indipendente dal bus (doppio guasto accettato, finecorsa/arresti meccanici); RESET expander con pull-down e rilascio da firmware come protezione | Decisione utente |
| 2026-10-22 | IF-012: pin liberati spostando gli I/O digitali lenti su expander I²C (S3-Tiny resta); aggiunti vincoli di stato sicuro al reset, ENA pistone indipendente dal bus, bus I²C separato | Decisione utente |
| 2026-10-23 | a8: ingressi analogici `IN_VALVE_SENSE`, `IN_PISTON_SENSE`, `GRY_SNS` su secondo ADS1115 (0x49) sul bus sensori; liberati IO1, IO2, IO4. Rischio accettato: blocco del bus sensori = nessuna misura di corrente su valvola/pistone (EL-003, EL-004) | Decisione utente |
| 2026-10-23 | IF-012 (c): bus I²C unico per expander e sensori, rischio accettato; verifica in a8 §2.4: pull-up 2,2 kΩ (non 4,7 kΩ), 100 kHz iniziali, arresto/recupero via `EXP_RESET` | Decisione utente |
| 2026-10-26 | Progetto diviso in due PCB: idraulica (chiare, grigie, pompa, motori) ed elettrica (shunt, inverter, relè globale). Requisiti, componenti, schemi e simulazioni spostati in `board-h2o/` ed `board-thunder/`; il comune resta in `docs/` e `hardware/`. Nuovi: pompa (NEW-1), relè globale (NEW-2), OPEN-17 | Decisione utente |
| 2026-10-26 | Un ESP32-C6-Zero per scheda (sostituisce S3-Tiny), Zigbee primario + Wi-Fi OTA, nessun link fra le schede, alimentazioni indipendenti; IMU e GPS → idraulica, RS485 → elettrica; IF-012 Ethernet rimosso (OPEN-16 chiuso); OPEN-17 ridotto | Decisione utente; verifica docs ESPHome |
| 2026-10-26 | Ingressi opto: IN-CAB, IN-CEL, IN-AUX1 → elettrica; IN-AUX2 → idraulica (EL-006/008/009 spostati); foglio a1 e simulazione in `board-thunder/`; OPEN-12 → elettrica | Decisione utente |
| 2026-10-26 | Mappa pin per scheda senza expander I²C (confermata); strapping GP4/5/15 chiusi sul datasheet ESP32-C6 v1.5; uscite di sicurezza solo sui pin senza pull al reset | Decisione utente; datasheet Espressif |
| 2026-10-30 | Scheda idraulica: protezione di ingresso e di Vmot **solo sulla logica**, carichi non protetti (firmware: nessuna attuazione senza tensione letta). Nuovo REQ-EL-014 (idraulica). EL-001/EL-002 valgono per la sola rete di logica della scheda idraulica | Decisione utente |
| 2026-11-04 | Scheda idraulica: nuovo REQ-EL-015 (sopravvivenza allo sgancio del BMS per sovracorrente > 200 A, sorgenti MPPT/DC-DC/inverter attive; nessun funzionamento richiesto durante l'interruzione, ripartenza automatica). Livello/durata della sovratensione e perimetro carichi: punto aperto in `board-h2o/frd.md` | Decisione utente (scenario e criterio); valori Assumed |
| 2026-12-10 | Scheda idraulica rev. 1 chiusa: requisiti allineati allo schematico EasyEDA (mappa dell'expander, `SIG_ENA_SW` su GP15, contatto della telecamera su `Vmot`, pilota della pompa su `Vin`, R56 montata); assegnati EL-014/015/016 e IF-013; scostamenti in `board-h2o/frd.md` §5 | Chiusura rev. 1 |
| 2026-12-10 | Documentazione della scheda idraulica riscritta in forma discorsiva (`board-h2o/frd.md` e fogli `board-h2o/schematic/a2…a10`); la specifica congelata del 2026-11-18 è fusa in quei file (ID `S-*` conservati) | Chiusura rev. 1 |
| 2026-12-11 | Rimossi `old/` (archivio rev. 1, resta nella storia git) e `sim/` di root (runner generico non usato) | Pulizia repo, decisione utente |
| 2026-12-11 | Scheda h2o: requisiti in inglese, rinumerati `H2O-<AREA>-NNN` in 5 aree (`board-h2o/requirements/`), con dimensionamento e next step; `frd.md` e `schematic/` di scheda eliminati. REQ-EL-005 e OPEN-13 spostati su board-thunder | Decisione utente |
| 2026-12-14 | Scheda h2o rev. 1: repo allineato per il merge su `dev` (contesto e OPEN-17 aggiornati a ESP32-C6-Zero/Zigbee e mappa pin realizzata, PDF dello schematico rinominato). Punti aperti e issue #5–#13 rinviati alla revisione v2 | Chiusura rev. 1, decisione utente |
