# A8 — Mappa pin della scheda idraulica (ESP32-C6-Zero)

Requisiti: REQ-SW-001, REQ-SW-002, REQ-EL-003, REQ-EL-004, REQ-EL-010, REQ-EL-011, REQ-EL-012, REQ-EL-013, REQ-EL-016, REQ-IF-001, REQ-IF-002, REQ-IF-003, REQ-IF-004, REQ-IF-011, REQ-IF-013. Pin del modulo, regole di reset e fonti: [`../../hardware/schematic/a8_esp32_c6_zero_pinout.md`](../../hardware/schematic/a8_esp32_c6_zero_pinout.md). Riferimento: schematico "Hydronic System" V1.0, foglio 4, riletto dal vivo il 2026-12-10.

## 1. Il vincolo: pochi pin, e non tutti sicuri

Il modulo Waveshare ESP32-C6-Zero (U12) ha 22 GPIO nominali, ma non tutti sono utilizzabili:
- **pin riservati:** GP8 (LED RGB e strapping), GP9 (tasto BOOT) e GP12/GP13 (USB, che serve per il primo flash e per il debug);
- **pin sul retro:** GP6, GP7 e GP23 sono piazzole castellate scomode da saldare, quindi sono stati tenuti come scorta (indicazione dell'utente del 2026-10-26);
- **pin con pull-up debole:** il datasheet ESP32-C6 v1.5 dà a GP6 e GP16…GP23 un pull-up di ≈ 45 kΩ al reset. Un'uscita di potenza su questi pin si accenderebbe per un istante a ogni avvio.

Restano **otto pin sicuri sul perimetro** (GP0…GP5, GP14, GP15) per tutto ciò che deve restare spento con l'MCU in reset (REQ-SW-002), più i pin del lato destro per i bus.

Quando la scheda ha accolto pompa e CAN (2026-10-28), i segnali sono diventati più dei pin. L'utente ha allora riaperto la decisione "niente expander" e ha scelto un **TI PCA9536DGKR** (U15, 4 bit, indirizzo fisso 0x41) per i segnali lenti e non critici. Il criterio è stato: sui pin nativi tutte le uscite che muovono qualcosa (valvola, pistone, pompa, eccitazioni dei sensori) e i bus; sull'expander i relè ausiliari e l'ingresso del rail attuatori, che il firmware legge in polling.

## 2. La mappa

| Pin U12 | GPIO | Segnale | Perché qui |
|---|---|---|---|
| 1 / 2 / 3 | 5V / GND / 3V3 | `+5V` (a valle di D17) / GND / `+3V3` (uscita dell'LDO del modulo) | alimentazione (`a10`) |
| 4, 5 | GP0, GP1 | `OUT_VALVE_OPEN`, `OUT_VALVE_CLOSE` | uscite sicure; interblocco rosso/blu solo software |
| 6, 7 | GP2, GP3 | `OUT_LINEAR_MOTOR_DIR`, `OUT_LINEAR_MOTOR_ENA` | uscite sicure |
| 8 | GP4 | `WASTE_TANK_CMD` (eccitazione sonda grigie) | uscita sicura; MTMS è strapping solo per l'SDIO, senza effetto |
| 9 | GP5 | `CLEAN_TANK_CMD` (eccitazione livello chiare) | uscita sicura; spostata da GP21 per non far passare corrente nel sender al boot |
| 10 | GP22 | `CAN_RX` (U14.4, TP4) | TWAI via GPIO matrix |
| 11 | GP21 | `CAN_TX` (U14.1, TP3) | il pull-up al reset tiene il bus recessivo: innocuo |
| 12 | GP20 | `ONEWIRE` (DS18B20 su U10, pull-up R53 4,7 kΩ) | |
| 13 / 14 | GP19 / GP18 | `SCL` / `SDA` (pull-up R55/R54 2,2 kΩ, TP6/TP5) | |
| 15 | GP15 | `SIG_ENA_SW` (ingresso dallo switch di enabling, TP9) | ingresso diretto, vedi §3 |
| 16 | GP14 | `OUT_PUMP_ENA` | uscita sicura e senza il vincolo JTAG di GP15 |
| 17 / 18 | GP17 (RX) / GP16 (TX) | GPS: U9.3 (TX del modulo) / U9.2 (RX del modulo) | UART0; all'avvio la ROM stampa i suoi log su GP16 |
| — | GP6, GP7, GP23 | liberi | scorta sul retro |
| — | GP8, GP9, GP12, GP13 | non usati | LED, BOOT, USB |

| PCA9536 U15 | Pin | Segnale | Direzione |
|---|---|---|---|
| IO0 | 1 | `AUX_CMD` → K1, uscita "Enable Switch" su CN1 (EL-016) | uscita |
| IO1 | 2 | `CAM_PWR_CMD` → K2, alimentazione della telecamera su CN3 (EL-012) | uscita |
| IO2 | 3 | `SIG_ACT_RAIL` ← U5, presenza di `Vmot` (EL-013) | ingresso |
| IO3 | 5 | TP1, libero | — |

La piedinatura del PCA9536 in VSSOP-8 (1 IO0, 2 IO1, 3 IO2, 4 GND, 5 IO3, 6 SCL, 7 SDA, 8 VCC) è quella del datasheet TI registrata in `../components.md`. La numerazione dei pin del simbolo di U12 è stata ricavata per coerenza (pin 4…9 = GP0…GP5, pin 10…18 in ordine inverso rispetto al pinout Waveshare) e trova conferma in CAN, GPS e I²C e nelle etichette del PDF dello schematico.

**Bilancio:**
- **pin perimetrali:** tutti e quindici usati;
- **uscite native:** sette (valvola, pistone, eccitazioni, pompa), tutte su pin sicuri;
- **expander:** due uscite e un ingresso, più una riserva su TP1;
- **retro:** nessun pin usato.

## 3. Perché lo switch di enabling è su un pin nativo

Le prime versioni della mappa mettevano lo switch di enabling (`SIG_ENA_SW`) sull'IO0 dell'expander. Lo schematico realizzato lo porta invece **direttamente su GP15**. Così l'abilitazione della pompa, che il firmware concede solo con lo switch attivo (S-AUX-08), non dipende dal bus I²C.

GP15 è un pin di strapping JTAG, ma con le eFuse di fabbrica il suo valore è ignorato. Se `EFUSE_JTAG_SEL_ENABLE` fosse bruciato, il pin dovrebbe solo essere pilotato e mai flottante: l'uscita dell'opto U1 con il pull-up R1 da 12 kΩ soddisfa questa condizione (`a8_esp32_c6_zero_pinout.md` §3). Le eFuse vanno comunque lette sul pezzo con `espefuse summary`.

## 4. Le uscite sull'expander e lo stato sicuro

Il PCA9536 **non ha pin di RESET né di interrupt**: si legge in polling ogni 10–50 ms e non costa pin all'MCU. Questo impone tre condizioni alle uscite K1 e K2:

1. **Pull-down forte sul gate.** All'accensione i pin sono ingressi con pull-up debole (≈ 100 kΩ) e quindi alti. Il pull-down sul gate dei BSS138 Q1/Q3 deve vincere quel pull-up: con **R10 = R21 = 4,7 kΩ** il gate resta a ≈ 0,15 V e i relè restano diseccitati. Con i 47 kΩ delle prime bozze sarebbe salito a ≈ 1 V, vicino alla soglia.
2. **Ordine di scrittura in firmware.** Il registro delle uscite parte a 1111 1111: il firmware deve scrivere 0 nell'Output Port **prima** di configurare i pin come uscite, altrimenti i relè scattano per un istante. L'ordine usato da ESPHome `pca9554` va verificato con l'oscilloscopio.
3. **Nessun reset dell'expander.** Dopo un reset della sola MCU, o con il bus bloccato, K1 e K2 restano nell'ultimo stato e tornano a riposo solo togliendo l'alimentazione. L'utente l'ha accettato (S-AUX-05): sono uscite non critiche e il firmware le spegne all'avvio.

## 5. Bus I²C e ADC

Un solo bus I²C (GP18/GP19, pull-up 2,2 kΩ, 100 kHz all'inizio) collega cinque dispositivi senza conflitti di indirizzo:

| Dispositivo | Indirizzo | Ruolo |
|---|---|---|
| LSM6DSOX U13 | 0x6A (SA0 = GND) | assetto (`a7`) |
| MMC5983MA U11 | 0x30 | heading (`a7`) |
| INA219 U4 | 0x40 | livello acque chiare (`a4`) |
| PCA9536 U15 | 0x41 | expander |
| ADS1115 U16 | 0x49 (ADDR = 3V3) | correnti e sonda grigie |

Il bus unico è un compromesso accettato dall'utente il 2026-10-23. Se si blocca, la scheda perde misure di corrente, livello e sonda, la lettura del rail attuatori e il comando di K1/K2, che restano nell'ultimo stato. Il doppio guasto "bus bloccato + finecorsa difettoso" è stato accettato esplicitamente.

L'**ADS1115** (TI SBAS444E, Fig. 4-2 e Tab. 4-1) raccoglie le uscite dei tre INA180 e la sonda delle grigie: A0 `IN_LINEAR_MOTOR_SENSE`, A1 `IN_VALVE_SENSE`, A2 `IN_PUMP_SENSE`, A3 `WASTE_TANK_SENSE`. Lavora single-ended, in polling, con il pin ALERT non collegato.
- **Fondo scala e risoluzione.** Il fondo scala è **±4,096 V**: con ±2,048 V la sonda grigie e il pistone saturerebbero. A questo fondo scala un LSB vale 125 µV, cioè 0,5 mA sul canale della pompa. Il limite pratico è l'offset degli INA180 (≈ 30 mA su 5 mΩ), da togliere con lo zero in calibrazione.
- **Protezione e filtro degli ingressi.** Ogni ingresso passa per 1 kΩ in serie e 100 nF verso massa. A0…A2 hanno uno Zener da 3,3 V (D11, D15, D6), perché gli INA180 alimentati a 5 V possono salire fino a ≈ 4,4 V, oltre il massimo assoluto dell'ADC (VDD + 0,3 V). A3 ha il doppio diodo BAT54S D1. Il filtro da 1 kΩ / 100 nF (1,6 kHz) non è un vero antialiasing, ma non serve: le soglie firmware lavorano su centinaia di millisecondi.

## 6. Punti di test

TP1 IO3 dell'expander (libero) · TP2 3V3 · TP3 `CAN_TX` · TP4 `CAN_RX` · TP5 SDA · TP6 SCL · TP7 `+5V` · TP8 `Vmot` · TP9 `SIG_ENA_SW`.

## 7. Aperti

- **Firmware di prova da allineare.** `firmware/h2o-test.yaml` usa ancora la mappa delle prime bozze: switch di enabling su IO0, rail su IO1, K1 su IO2 e K2 su IO3. Sulla scheda IO0 è K1, IO1 è K2, IO2 è il rail e lo switch è su GP15. Va corretto prima di provare relè e ingressi; nello stato attuale il firmware pilota come uscita un ingresso opto.
- **eFuse del modulo:** da leggere con `espefuse summary` (GP15 e strapping).
- **Verifica dell'ordine di scrittura** dell'expander all'avvio (§4, punto 2).
- Capacità del bus I²C non stimata: se compaiono errori, scendere sotto i 100 kHz.
