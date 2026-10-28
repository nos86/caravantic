# A10 — Budget delle alimentazioni, scheda idraulica

Requisiti: REQ-EL-007 (consumo a riposo, Open, OPEN-08), REQ-SW-001, REQ-SW-002. Stato: **Proposto / Assumed**, 2026-10-26. Perimetro: solo la **logica** (5 V, 3V3 e relativa corrente dal 12 V). Pompa, pistone, valvola e telecamera hanno il loro fusibile e non fanno parte di questo budget. Scheda elettrica: **non calcolata**.

**Decisione (Confirmed, utente 2026-10-26):** il 3V3 viene dal regolatore on-board del modulo ESP32-C6-Zero (pin 5V → LDO → pin 3V3 come uscita); un TPS560430X per scheda genera il 5 V da 12–14,6 V. Nessun regolatore 3V3 sulla scheda.

## 1. Fonti e peso

| Dato | Fonte | Peso |
|---|---|---|
| ESP32-C6: TX Wi-Fi 354 mA (802.11b, 21 dBm, 100 % duty), 300 mA (54 Mbps), TX 802.15.4 a 20 dBm 305 mA e a 12 dBm 187 mA, RX 802.15.4 74 mA, modem-sleep 17–28 mA, light-sleep 180 µA, deep-sleep 35 µA; misure a 3,3 V, 25 °C | Datasheet ESP32-C6 v1.5, Tab. 5-7…5-11, letto il 2026-10-26 | costruttore |
| INA180: alimentazione 2,7–5,5 V, I_Q max 300 µA, PSRR max 40 µV/V, offset max ±150 µV a V_S = 5 V, uscita lineare da 0,5 V a V_S − 0,5 V | `idraulica/components.md` (TI SBOS741H, letto dal verificatore) | costruttore, già nel registro |
| INA219 ≤ 1 mA, DS18B20 ≤ 1,5 mA (a 5 V, non a 3,3 V) | `a4_serbatoio_chiare.md` | costruttore, già nel registro |
| LSM6DSOX, MMC5983MA, ADS1115: ordine di grandezza ≤ 1 mA ciascuno | **memoria, non riletti** | debole; irrilevanti sul totale |
| GPS: modulo **GY-NEO6MV2** (NEO-6M), indicato dall'utente il 2026-10-26. Chip: VCC 3,0–3,6 V; I_cc acquisizione 47 mA, tracking 37 mA (max performance) o 11 mA (eco), **picco 67 mA** a 3,6 V (misurato a 1 Hz) | u-blox NEO-6 Data Sheet GPS.G6-HW-09005, Tab. 10 e 11, letto il 2026-10-26 | costruttore (chip) |
| GY-NEO6MV2: "3–5 V" in ingresso, LDO a bordo, LED, EEPROM, batteria di backup | titolo dell'offerta Amazon; **schema del modulo non visto**, LDO e sua caduta non noti | debole |
| LDO di bordo 800 mA (ME6217C33M5G) | pagina prodotto Waveshare; datasheet LDO **non letto** | debole |

## 2. Rail 3V3 (carichi a valle dell'LDO del modulo)

| Carico | Tipico/continuo | Picco |
|---|---|---|
| ESP32-C6 (chip + flash) | 17…28 mA (modem-sleep) / ≈ 100 mA (Zigbee router in ascolto: RX 74 mA + CPU) | **354 mA** (Wi-Fi TX) |
| GPS GY-NEO6MV2 (dati del chip, senza LED/LDO del modulo) | 47 mA (tracking 37 mA) | 67 mA |
| INA219, ADS1115, LSM6DSOX, MMC5983MA | ≈ 3 mA | ≈ 4 mA |
| DS18B20 | < 1,5 mA | 1,5 mA |
| 3 ingressi opto (pull-up, attivi) | ≈ 1 mA | 1,1 mA |
| Eccitazione livello (`LVL_EN`, impulso) | — | 8 mA per 10 ms |
| **Totale** | **≈ 70…80 mA (modem-sleep) / ≈ 155 mA (Zigbee in ascolto)** | **≈ 440 mA** |

Contro 800 mA: margine ≈ 45 % al picco. **Non serve un regolatore 3V3 sulla scheda**, se il dato dell'LDO (non verificato) regge e se il Wi-Fi non trasmette in continuo con il GPS acceso. Dissipazione dell'LDO da 5 V: 1,7 V × 0,44 A ≈ 0,75 W al picco, 1,7 V × 0,155 A ≈ 0,26 W in ascolto: per il picco serve il datasheet (SOT-23-5, 60 °C ambiente).

**GPS sul 3V3 o sul 5 V?** Il chip vuole 3,0–3,6 V; il modulo ha un LDO a bordo (non documentato). Alimentato dal 3V3 del modulo ESP (3,3 V − caduta dell'LDO del GY-NEO6MV2), il chip potrebbe vedere meno di 3,0 V: **da misurare sul pezzo**. Dal 5 V l'LDO del GPS regola in sicurezza (≈ 85 mW persi sul modulo) e il 3V3 scende a ≈ 370 mA di picco; il carico sul convertitore 5 V **non cambia** (440 mA in entrambi i casi). Proposta: **GPS su 5 V** (se la scheda lo accetta davvero: "3–5 V" è dal titolo dell'offerta). I livelli UART sono a 3,3 V (chip a VCC 3,0–3,6 V, V_OH = VCC − 0,4 V), compatibili con il C6.

## 3. Rail 5 V

| Carico | Corrente |
|---|---|
| Modulo ESP32-C6-Zero (pin 5V → LDO): uguale al 3V3 + I_Q dell'LDO | ≈ 70…155 mA, **picco ≈ 0,44 A** |
| 3 × INA180 (valvola, pistone, pompa), 300 µA max ciascuno | ≤ 0,9 mA |
| **Totale** | ≈ 0,07…0,16 A, **picco ≈ 0,44 A** |

Dal 12 V: ≈ 5 V × 0,155 A / 0,85 / 12,5 V ≈ 75 mA in ascolto continuo (η 0,85 assunto, non verificato); al picco ≈ 210 mA. Convertitore: vedi §7.

## 4. Carichi a 12 V di logica (non a valle del 5 V)

Bobine dei relè (IM06 della telecamera ≈ 15 mA; relè del pistone ST8N-2C-12S ≈ 133 mA in "avanti", da `components.md`) e LED degli opto-pilota sono su +12 V e non vanno nel budget del convertitore.

## 5. Il 5 V serve solo per gli INA180?

**No, e viceversa.** Il 5 V serve già al **pin 5V del modulo** (≈ 0,4 A al picco): gli INA180 aggiungono < 1 mA e non lo giustificano. La domanda vera è se, alimentando il modulo diversamente (3V3 diretto), il 5 V resterebbe solo per loro.

INA180 a 3,3 V invece che a 5 V (range 2,7–5,5 V):

| Voce | Esito a V_S = 3,3 V |
|---|---|
| Offset max | 150 µV + PSRR 40 µV/V × 1,7 V = **≈ 218 µV** (calcolo mio) |
| Offset in corrente | pompa (5 mΩ) ≈ 44 mA; pistone (3 mΩ) ≈ 73 mA; valvola (18 mΩ) ≈ 12 mA: tolti dalla calibrazione di zero; resta la deriva (1 µV/°C) |
| Swing lineare | fino a V_S − 0,5 = 2,8 V (nominale), 2,64 V con 3V3 a −5 %: sopra il fondo scala ADC di 2,45 V, con margine ≈ 0,2…0,35 V |
| Guadagno | garantito (±1 %) solo a 5 V; a 3,3 V **non garantito**: calibrazione a fondo scala (già prevista, EL-011) |
| Letture sotto 30–50 mA (secco della pompa) | già inaffidabili a 5 V; peggiorano |

Quindi gli INA180 **funzionano a 3,3 V** (non verificato al banco). Con il 5 V già presente per il modulo non c'è motivo di toglierli dal 5 V: specifiche garantite, più swing, costo zero. Se invece si alimentasse il modulo a 3V3 con un buck dedicato (scartato in questo budget), il 5 V non servirebbe a nessuno e gli INA180 passerebbero a 3,3 V con la calibrazione di zero e di fondo scala come unico costo.

## 6. Convertitore 12 → 5 V: TPS560430X (scelta utente, 2026-10-26)

Fonte: TI TPS560430 SLVSE22B (rev. giugno 2018), letto il 2026-10-26. **X** = 1,1 MHz, PFM, uscita **regolabile** (partitore FB, V_REF 1,0 V); la variante a 3,3 V fisso è X3F (FPWM).

| Parametro | Datasheet | Esito |
|---|---|---|
| I_OUT continua | 600 mA; limite di picco dell'induttore 0,8–1,4 A | picco di carico 0,44 A: **margine 27 %** sulla continua; i burst di TX (≈ 0,35 A, ms) vanno assorbiti dai condensatori di uscita |
| V_IN operativa | 4–36 V (soglia UVLO salita 3,55–4,00 V) | 12–14,6 V (EL-001): OK |
| **V_IN assoluta max** | **38 V** | **nessun margine sui picchi a ≈ 38 V** della linea (EL-010): EL-002 impone clamp con V_C < rating del regolatore, cioè **< 38 V ai capi del TPS con l'impedenza serie conteggiata**. Da dimostrare sul clamp scelto; sopra 36 V il datasheet non garantisce nulla |
| V_OUT | 1,0 V … 95 % di V_IN | 5 V: OK |
| t_ON min | 60 ns | a 36 V e 5 V: ≈ 126 ns (1,1 MHz): OK |
| I_Q / spegnimento | 80 µA tip., 120 max (condizione "non PFM, non commuta"); I_SHDN 3 µA | contributo a OPEN-08: ≈ 1 mW a 12 V; il valore PFM a vuoto non è nella tabella letta |
| Dissipazione | η ≈ 85 % assunto: ≈ 0,4 W al picco, ≈ 0,13 W in ascolto; R_θJA 116…173 °C/W (JEDEC, non da usare per il progetto) | ≈ +50 °C al picco: a 60 °C ambiente entro 125 °C solo per burst; rame abbondante |

Un solo TPS560430X per scheda copre tutto il 5 V. **Non serve un secondo TPS per il 3V3** (il 3V3 resta sull'LDO del modulo, §2). Se si volesse alimentare il modulo a 3V3 diretto servirebbe la variante X3F, non la X, e si ricadrebbe nelle riserve del §5 e nell'OR-ing con l'USB.

## 7. Pin 5V del modulo con USB inserita: diodo sull'uscita del TPS

**Cosa fa il modulo (schema Waveshare ESP32-C6-Zero, pag. 1, letto come immagine il 2026-10-26):** D1 **B5819WS** (Schottky) fra VBUS (J1) e la rete `VCC_5V`; verso di conduzione **VBUS → VCC_5V** (barra del simbolo sul lato `VCC_5V`). `VCC_5V` è la stessa rete del pad **5V** e dell'ingresso dell'LDO U1 (ME6217C33M5G, C3 0,1 µF + C4 10 µF). Quindi: il pad 5V è già "OR-ato" con l'USB tramite D1.

| Caso | Comportamento | Esito |
|---|---|---|
| 12 V presente, USB assente | TPS → pad 5V → LDO; D1 spento | normale |
| 12 V presente, USB inserita | D1 conduce solo se V_VBUS − V_F(D1) > V_TPS: con TPS a 5,0 V e VBUS 4,75…5,25 V (valori USB tipici, non dal datasheet letto) il carico passa per lo più sul TPS; se VBUS è alto o il TPS basso (tolleranza del partitore) il carico si divide o passa all'USB (fino a ≈ 0,44 A al picco, entro i limiti USB 500/900 mA) | accettabile, nessun danno |
| **Verso l'USB** (TPS → VBUS) | bloccato da D1 | **nessuna retroalimentazione dell'host**, senza diodo sul TPS |
| **12 V assente, USB inserita** (flash da banco) | `VCC_5V` ≈ VBUS − V_F ≈ 4,6…4,8 V arriva anche **sull'uscita del TPS** (rete 5 V comune) | **problema, vedi sotto** |

**Il problema (ragionamento mio, non dal datasheet TI, che dice solo "startup con uscita pre-polarizzata"):** con VIN = 0 e l'uscita a ≈ 4,7 V, la corrente passa dall'induttore e dal body diode del MOSFET high-side verso VIN e porta la rete 12 V a ≈ 4 V. Conseguenze: (1) tutto ciò che sta sul 12 V di logica riceve una tensione parassita; (2) il pin EN del TPS, se collegato a VIN o a un partitore, può superare la soglia (rising 1,1…1,36 V) e il regolatore tenta di avviarsi su un ingresso retroalimentato, con ripartenze imprevedibili (UVLO rising 3,55…4,00 V). L'effetto dipende dalla catena d'ingresso (non ancora disegnata): un MOSFET ideal-diode di protezione a monte potrebbe bloccarlo, ma non è da dare per scontato.

**Proposta (Assumed): un diodo Schottky in serie all'uscita del TPS**, anodo sull'uscita, catodo sulla rete 5 V (pad 5V, INA180, GPS):
- corrente ≥ 1 A (picco 0,44 A), V_R ≥ 10 V (inversa massima ≈ 4,8 V con USB e 12 V assente), V_F ≤ 0,45 V a 0,5 A;
- **caduta ≈ 0,4 V ⇒ ≈ 0,18 W** a 0,44 A al picco: package da ≥ 0,5 W (SMA o SOD-123F), non SOD-323;
- la rete 5 V scende a ≈ 4,6 V: LDO del modulo (ME6217: dropout 180 mV da un listino di terzi, ingresso massimo 6,5–7 V da una wiki di terzi, **datasheet Micro One non letto**, per 800 mA un listino cita VIN ≥ V_OUT + 1,0 V = 4,3 V ⇒ **margine solo 0,3 V**), INA180 (2,7–5,5 V) e GPS (LDO proprio, 3–5 V dichiarati in offerta): compatibili;
- partitore FB del TPS: due opzioni. (a) FB **a monte** del diodo, regolato a 5,0 V: rete 5 V ≈ 4,6 V, l'USB (≈ 4,5…4,95 V dopo D1) può prendere parte del carico; (b) FB **a valle** del diodo, regolato a 5,0 V sul carico: precisione sul modulo, ma il diodo entra nell'anello e il condensatore di uscita deve stare a valle. **Raccomando (a)**, **ma solo con un condensatore di uscita a monte del diodo** (§7.1): senza, FB legge un nodo non filtrato e la regolazione è instabile (**correzione del 2026-10-28**: la frase precedente "nessuna sorpresa di stabilità" valeva solo con quel condensatore). Il caso "USB che sostiene il carico" non è un danno.
- Il diodo toglie il problema del body diode e dell'EN senza dipendere dalla catena d'ingresso. Resta da verificare che a 12 V assente e USB inserita l'ingresso del TPS stia a ≈ 0 V (leakage inverso del Schottky a 4,7 V: µA).

**Non verificato:** il B5819WS e l'orientamento di D1 sono letti dal disegno (simbolo), non da misura sul modulo: **controllare con multimetro sul pezzo** (continuità e caduta fra VBUS e pad 5V). Potrebbero esserci revisioni diverse del modulo (Zero vs Zero-B).

## 7.1 Dimensionamento del buck 12 → 5 V (revisione del 2026-10-28, da screenshot dell'utente) — **Proposto / Assumed**

Schema letto: U8 TPS560430XDBVR, L1 100 µH, D4 SS14 in serie all'uscita, R23 95,3 kΩ / R24 22,1 kΩ (FB a monte di D4), C22 15 µF dopo D4, C9 100 nF (CB–SW), C24 4,7 µF + C21 100 nF in ingresso, EN da partitore R39 953 kΩ / R40 332 kΩ. Il circuito era nato per 24 V. Fonte: TI SLVSE22B rev. B (giu. 2018), letto dal verificatore sul **testo estratto** delle pagine TI (non sul PDF), **mono-fonte**; pagine non leggibili: §8.4.4, §9.2.2.5–9.2.2.7, §11.1.2. **SS14: nessun datasheet letto** (V_F, I_R a 5 V e 100 °C sono ipotesi mie).

| # | Elemento | Esito | Modifica |
|---|---|---|---|
| 1 | Cout a monte di D4 | **Mancante.** Il partitore FB legge il nodo a destra di L1, senza condensatore: C22 è dopo il diodo e non lo filtra | **Aggiungere 22 µF / 16 V X7R sul nodo L1–D4–R23.** TI Table 1 (1,1 MHz, 5 V): 22 µF / 10 V; esempio TI: min calcolato 8,3 µF (condizioni non note). Si usa 16 V per il derating a 5,3 V (percentuale non verificata) |
| 2 | L1 | 100 µH: ondulazione 30–40 mA (5–7 % di 0,6 A) contro K_IND 20–60 % raccomandato (§9.2.2.4); L max non dato dal datasheet | **18 µH** (TI Table 1) o 22 µH; **I_sat ≥ 1,6 A** (limite di picco max 1,4 A), DCR ≲ 0,2 Ω. Con 18 µH: ΔI ≈ 170 mA a 14,6 V, ≈ 230 mA a 36 V; picco ≈ 0,55 A < 0,8 A (min); valley ≈ 0,33 A < 0,62 A (min) |
| 3 | C24, C21 | Tensione nominale non visibile; picchi clampati fino a ≈ 36–38 V | **≥ 50 V X7R**; C21 vicino ai pin VIN/GND. C_IN raccomandato da TI (§9.2.2.6) **non letto**: 4,7 µF + 100 nF è la scelta usuale, non verificata |
| 4 | C9 | 100 nF: valore TI; ≥ 16 V da fonte non della rev. B (debole) | invariato, ≥ 16 V |
| 5 | R23/R24 | V_REF 1,000 V ±1,5 % (−40…125 °C): nodo a monte di D4 = 5,31 V nominale, **5,15…5,48 V** con resistori 1 %; rail = nodo − V_F(D4) (≈ 0,28–0,45 V, ipotesi) ⇒ **≈ 4,7…5,2 V** | invariati. Sostituisce la stima "rete 5 V ≈ 4,6 V" del §7: R23 compensa già il diodo. R24 = 22,1 kΩ come TI; 45 µA nel partitore |
| 6 | R39/R40 (EN) | UVLO da EN: salita 4,3…5,3 V (tip. 4,8), discesa 3,7…4,7 V (V_EN_H 1,1/1,23/1,36 V; V_EN_L 0,95/1,10/1,22 V); EN < VIN, rispetta EN ≤ VIN + 0,3 V; ≈ 11 µA a 14,6 V | invariati: utile contro retroalimentazione da USB (EN resta a ¼ di VIN; collegato a VIN potrebbe salire sopra 1,1 V) |
| 7 | D4 SS14 | V_R ≈ 5 V su 40 V; ≈ 0,18 W a 0,44 A (SMA ok) | invariato; **datasheet SS14 da leggere** (V_F a 0,05–0,5 A, I_R a 5 V e 100 °C) |

Altri dati (TI, §7.3, §7.5, §7.7): I_OUT 0,6 A continui; limite di picco high-side 0,8 / 1,1 / 1,4 A; f_SW 0,935 / 1,10 / 1,265 MHz; t_ON min 60 ns (a 36 V e 5,3 V servono ≈ 134 ns); V_IN operativa 4…36 V, **assoluta 38 V**; UVLO interno 3,55 / 3,75 / 4,00 V; I_Q 80 µA tip. (PFM), 120 max; zero-cross low-side ≈ 20 mA (tipico).

**Fuori da questo foglio (clamp d'ingresso, EL-002):** con 38 V assoluti e 36 V operativi, "V_C < 38 V" non lascia margine: puntare a **V_C ≲ 34–35 V al picco reale**. Con EL-001 (16 V continui) basta uno standoff di 17–18 V; un clamp da 24 V (standoff 28–33 V) è troppo alto. P/N da scegliere e da verificare.

**Da controllare sul PDF prima di congelare:** limite assoluto di EN (letto solo sulla versione cinese ZHCSI48B della stessa rev.), I_LIMIT, C_OUT minimo (§9.2.2.5), C_IN (§9.2.2.6), comportamento PFM a carico minimo (§8.4.4). R_DS(on), t_ON min e zero-cross sono valori singoli, tipici.

**Rilettura dello schematico dopo le modifiche (2026-10-28, screenshot dell'utente):** L1 = **18 µH** ✓; **C22 = 22 µF spostato sul nodo L1–R23–anodo di D4** ✓ (è il Cout a monte del diodo: punti 1 e 2 applicati); D4 SS14 in serie verso la rete `+5V` (con punto di test "5V"); C9 100 nF, C24 4,7 µF, C21 100 nF, R23/R24, R39/R40 invariati. **Scostamento da chiudere:** a valle di D4 non c'è più nessun condensatore sul foglio (prima C22 15 µF): il disaccoppiamento della rete 5 V resta ai carichi (modulo con C4 10 µF, INA180, GPS). Con il diodo in serie il Cout a monte non sostiene i burst a valle (TX Wi-Fi ≈ 0,35 A) e la caduta di D4 varia con la corrente: **consigliato 10 µF / 10 V X7R a valle di D4** (valore mio, non verificato). Tensione nominale di C22 non visibile: **≥ 16 V X7R**.

## 8. Aperti

- Datasheet dell'LDO ME6217 (corrente reale, temperatura, dissipazione al picco), prima di dichiarare chiuso il 3V3.
- GY-NEO6MV2: schema reale del modulo (LDO, caduta, accettazione dei 5 V); consumo del modulo con LED; LSM6DSOX, MMC5983MA, ADS1115 da rileggere.
- Clamp d'ingresso (EL-002): V_C ≲ 34–35 V ai capi del TPS560430X a picco di corrente reale (§7.1); P/N del TVS da scegliere. Induttore, Cout a monte di D4 e C_IN: dimensionati in §7.1, P/N non scelti; SS14 da verificare.
- Modo di funzionamento Zigbee (router vs end device) e OPEN-08 (board sempre alimentata?): decidono il consumo a riposo.
- Quale ADC legge `IN_PUMP_SENSE`/`IN_*_SENSE` (a8: ADS1115 #2): il fondo scala dell'ADC cambia il margine di swing a 3,3 V.
- Efficienza del TPS560430X a 12 V / 5 V: dalla curva del datasheet (η = 0,85 è un'ipotesi).
