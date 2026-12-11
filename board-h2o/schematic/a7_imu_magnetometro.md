# A7 — Sensori di bordo: IMU, magnetometro e GPS

Requisiti: REQ-IF-001 (assetto e heading, Confirmed), REQ-IF-002 (GPS). Registro componenti: [`docs/components.md`](../../docs/components.md). Riferimento: schematico "Hydronic System" V1.0, foglio 4, e pick&place del 2026-11-06. Gli ID `S-IMU-*` e `S-GPS-01` vengono dalla specifica congelata del 2026-11-18.

## 1. A che cosa servono e quanto devono essere precisi (S-IMU-02)

L'assetto (roll e pitch) serve a dire se il camper è in piano quando si parcheggia; l'heading dice verso dove è orientato. Il requisito chiede **≤ 1° sull'assetto e ≤ 5° sull'heading**, con driver ESPHome nativi.

I due obiettivi non sono raggiungibili con i soli chip:
- **Assetto.** L'offset dell'accelerometro vale ±20 mg tipici, cioè ≈ 1,15°: da solo consumerebbe tutto il budget. Serve una taratura dello zero a camper livellato.
- **Heading.** L'errore di allineamento degli assi del magnetometro vale 1° tipico e 3° massimo (MEMSIC), e il camper è pieno di ferro. I ±5° si raggiungono solo con una **calibrazione hard-iron/soft-iron a camper montato** (rotazione a 360°) e con la compensazione dell'inclinazione. Il driver ESPHome `mmc5983` dà solo il campo X/Y/Z: heading, calibrazione e compensazione vanno scritti nel firmware.

## 2. I componenti (S-IMU-01)

I due chip sono stati congelati il 2026-10-22, su conferma dell'utente:
- **IMU: STMicroelectronics LSM6DSOX (U13).** Accelerometro e giroscopio in LGA-14L. Si usa solo l'accelerometro, a ±2 g o ±4 g; il giroscopio resta spento.
- **Magnetometro: MEMSIC MMC5983MA (U11)**, LGA-16. Ha una bobina interna di SET/RESET che ripristina il sensore dopo un campo di disturbo forte (oltre 10 G).

Entrambi stanno sul **bus I²C comune** a 3,3 V, senza pin di interrupt: ESPHome li legge in polling.

| Dispositivo | Indirizzo |
|---|---|
| U13 LSM6DSOX (SA0 a GND) | 0x6A (default del driver) |
| U11 MMC5983MA | 0x30 |
| U4 INA219 (livello chiare) | 0x40 |
| U15 PCA9536 (expander) | 0x41 |
| U16 ADS1115 (ADDR a VDD) | 0x49 |

Gli indirizzi sono tutti distinti.

**Collegamenti.** Seguono gli schemi applicativi dei due datasheet:
- **LSM6DSOX (ST DS12814 §7.1):**
  - CS a 3V3, per selezionare l'I²C;
  - SDO/SA0, SDx e SCx a massa;
  - pin ausiliari e interrupt non collegati;
  - 100 nF su VDD e su VDDIO.
- **MMC5983MA:**
  - SPI_CS a VDDIO, per selezionare l'I²C;
  - VDD e VDDIO a 3V3;
  - il pin **CAP** va a **C16 da 10 µF** verso massa. MEMSIC chiede almeno 10 µF a bassa ESR per gli impulsi di SET/RESET.

Le resistenze di pull-up del bus sono **R54/R55 da 2,2 kΩ**, una sola coppia per tutti i dispositivi. Sono più basse dei 4,7 kΩ ipotizzati all'inizio, perché sul bus ci sono cinque dispositivi. Con ≈ 100 pF il tempo di salita resta ≈ 0,19 µs, sotto i 300 ns del Fast-mode (valore da memoria, UM10204 non letta). I punti di test TP5/TP6 servono a misurarlo.

## 3. Dove sta il magnetometro (S-IMU-03)

Un filo con 10 A a 3 cm produce ≈ 67 µT, più del campo terrestre orizzontale (≈ 22 µT in Italia, valore da memoria). Un errore di 5° corrisponde a un disturbo di ≈ 2 µT. Nessuna distanza ottenibile su una scheda basta contro le correnti del pistone. La posizione serve a tenere lontani relè, induttori e ferro; le correnti forti si gestiscono nel firmware.

La regola di layout decisa dall'utente il 2026-10-22 è quindi:
- magnetometro in un angolo, lontano da relè, induttori, ferro e piste di potenza;
- piste di corrente inevitabili in coppia andata/ritorno affiancate.

Le distanze realizzate, misurate sul pick&place (Assumed: non validate al banco), sono:

| Da | Distanza dal magnetometro |
|---|---|
| L1 (induttore del buck) e U17 (convertitore) | ≥ 52 mm |
| Relè K1, K2, K3 | ≥ 54 mm |
| Connettori di potenza | ≥ 64 mm |
| Modulo U12 | ≈ 26 mm |
| Transceiver CAN | ≈ 9,5 mm |

Il modulo e il transceiver sono vicini, ma non portano correnti forti né materiale magnetico significativo; il loro effetto va comunque misurato.

**Nel firmware:** l'heading non si aggiorna mentre pistone, valvola, pompa o altri carichi ≥ ≈ 1 A sono attivi; si mostra l'ultimo valore valido. La calibrazione va fatta con i relè in uno stato noto.

**Allineamento degli assi.** IMU e magnetometro devono avere gli assi allineati per la compensazione dell'inclinazione. L'asse X va riportato in serigrafia e orientato rispetto alla marcia del camper.

## 4. Il GPS (S-GPS-01)

Il GPS è un **modulo esterno a cavo**, collegato al connettore **U9**: JST B4B-XH-A, 4 poli, passo 2,5 mm.

| Pin | Segnale |
|---|---|
| 1 | +5 V |
| 2 | RX del modulo (← TX del C6) |
| 3 | TX del modulo (→ RX del C6) |
| 4 | GND |

La piedinatura del connettore è Confirmed. Il modulo indicato è un GY-NEO6MV2 (NEO-6M), Assumed: tensione di alimentazione e livelli UART a 3,3 V vanno confermati sul pezzo, e baud e protocollo sono da definire.

**Difetto del PCB (issue #11):** U9 ha il footprint del modulo NEO-6M intero (26 × 35 mm) invece di quello del connettore JST. Lo schematico è corretto; la correzione va fatta sul PCB della prossima revisione.

## 5. Rischi e limiti

- **Rampa del 3V3.** MEMSIC chiede che l'alimentazione salga in ≤ 5 ms. Il 3V3 viene dal regolatore del modulo ESP32-C6-Zero, con C16 e gli altri condensatori sul rail: il tempo di salita va misurato.
- **Package LGA a pad nascosti.** Non si saldano a mano: servono stencil e reflow. La scheda rev. 1 è assemblata in fabbrica, quindi il rischio vale solo per eventuali riparazioni.
- **Disturbi magnetici dei carichi:** si gestiscono nel firmware (§3), non con la distanza.

## 6. Verifiche al banco

- [B] Roll e pitch entro ±1° rispetto a una livella digitale, a camper fermo.
- [B] Heading entro ±5° rispetto a una bussola di riferimento dopo la calibrazione, con i carichi spenti e accesi.
- [B] Con la scheda ferma, variazione del modulo del campo fra carichi spenti e ciascun carico acceso < 2 µT; altrimenti si escludono le letture durante quel carico.
- [B] Tempo di salita di SDA/SCL misurato su TP5/TP6, con tutti i dispositivi sul bus a 400 kHz.
- [B] GPS: fix con il modulo reale alimentato dal `+5V`.
