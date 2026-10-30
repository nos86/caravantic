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

Bobine dei relè (IM06 della telecamera ≈ 15 mA; relè del pistone K3 RTE24012, 360 Ω ≈ 33 mA a 12 V, da `components.md`; ST8N-2C-12S superato) e LED degli opto-pilota sono su +12 V e non vanno nel budget del convertitore.

## 5. Il 5 V serve solo per gli INA180?

**No, e viceversa.** Il 5 V serve già al **pin 5V del modulo** (≈ 0,4 A al picco): gli INA180 aggiungono < 1 mA e non lo giustificano. La domanda vera è se, alimentando il modulo diversamente (3V3 diretto), il 5 V resterebbe solo per loro.

INA180 a 3,3 V invece che a 5 V (range 2,7–5,5 V):

| Voce | Esito a V_S = 3,3 V |
|---|---|
| Offset max | 150 µV + PSRR 40 µV/V × 1,7 V = **≈ 218 µV** (calcolo mio) |
| Offset in corrente | pompa (5 mΩ) ≈ 44 mA; pistone (R36 5 mΩ) ≈ 30 mA; valvola (18 mΩ) ≈ 12 mA: tolti dalla calibrazione di zero; resta la deriva (1 µV/°C) |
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

## 9. Rilettura della netlist `Hydronic System.tel` (2026-10-28): designatori nuovi e budget ricalcolato — **Proposto / Assumed**

**Corrispondenza dei designatori (buck):** U8 → **U17** (TPS560430X, SOT-23-6: 1 CB, 2 GND, 3 FB, 4 EN, 5 VIN, 6 SW); L1 18 µH = **L1**; D4 (SS14) → **D17** (SMA, catodo sulla rete `+5V`); R23 95,3 kΩ / R24 22,1 kΩ → **R58 / R60** (R58 da SW-node a FB, R60 da FB a GND); R39 953 kΩ / R40 332 kΩ → **R57 / R59** (R57 da +12V a EN, R59 da EN a GND); C22 22 µF (Cout a monte) → **C24**; C24 4,7 µF (ingresso) → **C22**; C21 100 nF (ingresso) → **C23**; C9 100 nF (boot) → **C21**; **C25 22 µF nuovo** a valle di D17 (chiude lo scostamento del §7.1: era consigliato 10 µF). Test point: TP7 su `+5V`, TP2 su `+3V3`. Il 3V3 è l'uscita dell'LDO del modulo (U12.3, nessun regolatore sulla scheda, come deciso). I part number e le tensioni nominali dei condensatori **non sono nella netlist** (solo footprint 0805 e valore).

**Verifica del partitore dalle reti reali:** FB ($12N78) = R58.1 + R60.2 + U17.3; R58.2 sul nodo L1–D17–C24; R60.1 a GND ⇒ V_nodo = 1,000 × (1 + 95,3/22,1) = **5,312 V** nominale; **5,15…5,48 V** con V_REF ±1,5 % e resistori 1 % (calcolo mio su V_REF di TI SLVSE22B, già nel §7.1). Rail `+5V` = nodo − V_F(D17) ≈ **4,7…5,1 V** (V_F 0,30…0,47 V a 0,05…0,5 A, SS14 **non verificato**). EN ($12N82) = R57.1 + R59.2 + U17.4: V_EN = 0,2584 × V_IN: salita a V_IN ≈ 4,3…5,3 V (tip. 4,8), a 12 V 3,1 V, a 16 V 4,1 V, a 36 V 9,3 V (limite assoluto di EN ancora da leggere sul PDF, §7.1). Ondulazione dell'induttore (L = 18 µH, 1,1 MHz): 171 mA a 14,6 V, 229 mA a 36 V; ondulazione di tensione in uscita ≈ ΔI/(8·f·C) ≈ 2 mV con C_eff ≈ 10 µF (22 µF 0805 ha forte perdita con il bias a 5,3 V: **verificare C_eff sulla curva del costruttore, minimo TI ≈ 8,3 µF**). Esito: l'implementazione **risolve** i punti 1, 2 e lo scostamento di §7.1 (Cout a monte, 18 µH, C25 a valle).

**Carichi del 5 V, ricalcolati (GPS ora sul 5 V da U9.1; TCAN1042HV sul 5 V; INA180 U3/U7/U8 sul 5 V):**

| Carico | Tipico (modem-sleep / Zigbee in ascolto) | Picco |
|---|---|---|
| Modulo U12 (C6 + 3V3: LSM6DSOX 0,55 mA, MMC5983MA ≈ 0,5 mA, INA219 ≤ 1 mA, ADS1115 ≈ 0,15…0,25 mA (TI Fig. 5-2), PCA9536 µA, DS18B20 ≤ 1,5 mA, 2 pull-up opto 12 kΩ ≈ 0,55 mA, LVL_EN 8 mA/10 ms) | ≈ 32 / ≈ 104 mA | **≈ 366 mA** (Wi-Fi TX 354 mA) |
| GPS GY-NEO6MV2 (chip 47 mA acquisizione, 67 mA picco, + LED/LDO del modulo ≈ 10 mA, stima mia) | ≈ 50 mA | ≈ 80 mA |
| TCAN1042HV, VCC: 1,5…2,5 mA recessivo, 40…70 mA dominante su 60 Ω (180 mA max in guasto), duty del bus non noto | ≈ 3 mA (bus quasi fermo) | 70 mA |
| 3 × INA180 (300 µA max) | ≤ 1 mA | ≤ 1 mA |
| **Totale +5V** | **≈ 86 / ≈ 160 mA** | **≈ 0,52 A** |

Contro i 600 mA continui del TPS560430X: margine al picco **≈ 14 %** (prima 27 % con 0,44 A) solo nel caso estremo "Wi-Fi TX + GPS in acquisizione + CAN dominante" in coincidenza; in guasto del bus (180 mA) si arriva a ≈ 0,63 A (oltre i 600 mA per millisecondi, assorbito da C24/C25, picco del TPS 0,8…1,4 A). Dal 12 V (η 0,85, V_IN 12,5 V, ipotesi): **≈ 40 / ≈ 80 mA**, picco ≈ 260 mA. Perdite al picco: buck ≈ 0,41 W, D17 ≈ 0,47 V × 0,52 A ≈ 0,24 W (SMA ok), LDO del modulo (4,8 − 3,3) V × 0,37 A ≈ **0,55 W** (SOT-23-5, datasheet ME6217 ancora non letto: nel §2 era 0,75 W con il GPS sul 3V3, ora scende).

**Margine sul VCC del transceiver:** TCAN1042HV vuole VCC ≥ **4,5 V** (components.md, U_CAN). Caso peggiore: nodo 5,15 V − V_F(D17) ≈ 0,5 V = **≈ 4,65 V**, margine ≈ 0,15 V prima di ondulazione e cadute di pista: **stretto**. Da misurare su TP7 durante una trasmissione CAN con Wi-Fi attivo; se serve, alzare R58 da 95,3 kΩ a ≈ 100 kΩ (nodo 5,52 V nominale, 5,37…5,69 V; rail 5,0…5,4 V, entro i 5,5 V dell'INA180 e il limite ME6217 da wiki, da confermare). Non modificato.

**Caso USB senza 12 V:** D17 blocca il rientro (verso del diodo letto dalla netlist: catodo U17-lato-rete `+5V`, anodo sul nodo dell'induttore) e EN resta a 0 V: problema del §7 risolto come previsto.

**Assenza della catena d'ingresso (difetto, gravità alta):** nella netlist `+12V` è collegato direttamente al connettore P2 (P2.1) senza PTC/fusibile, MOSFET ideal-diode, TVS né filtro EMI: REQ-EL-001/EL-002 non sono realizzati sulla scheda (inversione di polarità, 16 V continui, V_C < 38 V del TPS560430X). Se la protezione è prevista fuori scheda (fusibile/TVS esterni) va dichiarato; altrimenti va aggiunta prima di C22/C23/R57.

## 10. Protezione dell'alimentazione principale e di Vmot — solo logica (2026-10-30) — **Proposto / Assumed**

Requisito: REQ-EL-014. **Perimetro (Confirmed, utente 2026-10-30):** si protegge la logica; i carichi no, li protegge il firmware (nessuna attuazione senza tensione letta). Schema letto dalla netlist `Hydronic System.tel` (§9). Schematico non modificabile da qui: sotto, le modifiche da fare in EasyEDA.

### 10.1 Cosa è logica e cosa è carico (dalla netlist)

| Rete | Pin | Natura |
|---|---|---|
| **`+12V_IN`** (grezza, nuova) | P2.1, P3.1 (pompa +), D3.1 (ricircolo pompa), R11.2 con LED2 (indicatore pompa, **lasciato sulla rete grezza**, utente 2026-10-30), K1.3, K2.3 (comuni dei contatti ausiliari) | carichi / ingresso |
| **`+12V`** (logica, a valle della protezione) | U17.5 con C22 e C23, R57 (EN), K1.1 e K2.1 (bobine) con D2.1, D4.1, R4.2, R12.2 (LED), U2.4 (collettore del TLP293 di gate pompa), CN2.2 (alimentazione switch di enabling) | logica |
| **`Vmot`** (da collegare a P4.1) | sorgenti Q6/Q8, K3.14/K3.22, D9, D13/D16 (carichi); R37/R44 e D12/D14 (riferimento V_GS dei P-FET); R26 (sense `SIG_ACT_RAIL`); **bobina di K3 con D8 (`$2N11` = P4.1) e collettore di U6 (U6.4)**: logica che **resta su Vmot per scelta dell'utente (2026-10-30)** | carichi / sense / logica non protetta |

Difetto già noto, da chiudere insieme: **`Vmot` oggi non ha sorgente** (P4.1 sta su `$2N11`, separata). Serve l'etichetta `Vmot` sulla rete di P4.1 (ingresso del rail attuatori, da confermare); K3 e U6.4 restano sulla stessa rete (la bobina segue la presenza di Vmot).

### 10.2 12 V principale

```
P2.1 ──┬──────────────► +12V_IN: pompa (P3.1, D3), contatti K1.3/K2.3   (nessuna protezione sulla scheda)
       └─[PTC]─[SS14]─┬► +12V (logica) ──► U17 (buck), bobine K1/K2, LED, U2.4, CN2.2
                      └─[TVS SMBJ18A] verso GND
```

- **Ordine (vincolante):** PTC → Schottky → TVS. Il TVS è a valle, così la resistenza serie di PTC + diodo limita la corrente che deve assorbire (stessa logica della catena rev. 1, `old/…/01-power-supply.md` §1.3, ma solo sul ramo logico).
- **Perché uno Schottky e non il P-MOSFET ideal-diode della rev. 1:** la rev. 1 lo sceglieva sopra 2 A; qui la logica assorbe ≈ 0,3 A (buck ≈ 0,26 A al picco §9, bobine 2 × ≈ 9 mA, LED, LED dell'opto di enabling ≈ 10 mA), la caduta di ≈ 0,5 V costa ≈ 0,18 W e si risparmiano gate, zener e resistori. Stesso SS14 di D17 (una sola riga di BOM).
- **PTC: Littelfuse 1812L075/24DR (LCSC C207065), Proposto** — datasheet letto (PolySwitch 1812L, rev. 01/10/23, copia ospitata dal CERN; il sito Littelfuse dà 403): I_hold 0,75 A (20 °C), I_trip 1,50 A, V_max 24 V, I_max 100 A, R_min 0,110 Ω, R_1max 0,290 Ω, tempo di intervento 0,20 s max a 8 A. **I_hold a 60 °C ≈ 0,56 A** (tabella di derating: l'estrazione del testo ha le colonne sfalsate, riga attribuita per coerenza con la 1812L075; a 85 °C ≈ 0,36 A, a 70 °C ≈ 0,47 A) ≥ 0,35 A di progetto. Serve anche a proteggere le piste se il TVS va in corto: il fusibile esterno è dimensionato per la pompa. Alternativa LCSC non verificata: Ruilon SMD1812P075TF/24 (C12557; 0,75 A / 1,5 A / 24 V / 30 A, R 90 mΩ, R_1max 450 mΩ da pagina LCSC; PDF non scaricabile).
- **Caduta serie:** PTC ≤ 0,10 V (R_1max 0,29 Ω × 0,35 A) + SS14 ≤ 0,5 V (limite a 1 A, vedi fonti) ⇒ la logica vede ≥ ≈ 11,4 V con ingresso a 12 V. Bobine G6K-2F (pull-in 75 % ≈ 9 V, **datasheet della variante Y non letto**) e buck: compatibili. Gate pompa: ≈ 10,5 V ≥ 9 V (EL-010); a 16 V il gate resta clampato a 12 V da D5.
- **Clamp ai capi del buck:** V_C max 29,2 V a 20,6 A (Littelfuse) ⇒ margine 6,8 V sui 36 V operativi, 8,8 V sui 38 V assoluti. Con il PTC scelto la resistenza serie è bassa (0,11…0,29 Ω più la resistenza dinamica dello SS14, non da datasheet): per un picco di 38 V con **sorgente ideale** la corrente nel TVS può superare I_PP (stima ≈ 20…30 A, mia) e V_C salire a ≈ 30…32 V, ancora sotto i 36 V del buck; con una linea reale (≥ 0,5 Ω) resta sotto 20 A. **Resistore da 1 Ω in serie escluso per scelta dell'utente (2026-10-30)**, rischio accettato. Su una sovratensione prolungata il PTC apre prima che il TVS si scaldi.
- **Inversione −16 V:** lo SS14 blocca (V_RRM 40 V); il TVS è dopo il diodo e non vede l'inversione. Le correnti inverse della pompa (corpo di Q2) e dei contatti ausiliari restano sul fusibile esterno: **carichi non protetti per scelta**.
- **USB senza 12 V:** il diodo blocca il rientro dal 5 V come già D17 (§7).
- **Stato OFF:** nessun ramo nuovo permanente oltre a R57/R59 (≈ 11 µA a 14,6 V, già in §9).

### 10.3 Vmot — nessuna protezione (decisione utente 2026-10-30)

Nessun TVS, PTC o diodo su Vmot. **Decisione dell'utente: bobina di K3 (con D8) e collettore di U6 restano su Vmot**, anche se sono logica, quindi non sono protette. *Rischi residui accettati:* sovratensione e inversione su Vmot danneggiano i carichi (D9, D13, D16, corpo dei P-FET) e anche la bobina di K3 / D8 (in inversione D8 e il corpo di Q4 chiudono un corto verso GND) e U6 (BV_ECO del fototransistor 7 V circa, **dato non riletto**); il fusibile a monte apre. Il LED di U5 sotto inversione (12 V / 1 kΩ ≈ 12 mA contro V_R 5 V) è coperto dal diodo antiparallelo già proposto su U1/U5 (domanda 7).

### 10.4 Modifiche da fare in EasyEDA

1. Nuova rete `+12V_IN`: P2.1, P3.1, D3.1, R11.2, K1.3, K2.3. **Tutti gli altri pin oggi su `+12V` restano su `+12V` (logica).**
2. Inserire fra `+12V_IN` e `+12V`: PTC → SS14 (anodo lato `+12V_IN`) ; TVS SMBJ18A (catodo su `+12V`, anodo a GND) subito prima di C22/C23/U17.5.
3. Etichetta `Vmot` sulla rete di P4.1 (nessun TVS; K3 e U6.4 restano dove sono).
4. Verificare sul simbolo il pin 1 dello SMBJ (catodo) e il verso dello SS14. Un solo TVS sulla scheda.

### 10.5 Fonti e stato dei dati

TVS SMBJ18A, **due fonti indipendenti dei costruttori, lette direttamente dai PDF** il 2026-10-30: Littelfuse SMBJ (rev. 06/03/20) e Vishay SMBJ5.0A–188A (doc. 88392, rev. 09-Jan-2024): V_WM 18 V; V_BR 20,0…22,1 V a 1 mA; I_R ≤ 1 µA a 18 V; I_PP 20,6 A (Littelfuse) / 20,5 A (Vishay); **V_C 29,2 V a 20,6 A solo da Littelfuse** (la tabella Vishay estratta ha le righe interlacciate: non attribuito con certezza); P_PPM 600 W; V_F < 3,5 V a 50 A, I_FSM 100 A (8,3 ms), R_θJA 100 °C/W (Littelfuse). I dati di **temperatura di I_R** e il derating non sono stati letti. SS14, Vishay SS12–SS16 (doc. 88746, rev. 23-Apr-2020), **mono-fonte**: V_RRM 40 V, I_F(AV) 1 A, V_F max 0,50 V a 1 A (25 °C; nessun valore a 0,3 A), I_R 0,2 mA (25 °C) e 6 mA (100 °C) alla tensione nominale, I_FSM 40 A, R_θJA 88 °C/W su pad da 5 × 5 mm. Disponibilità LCSC e ciclo di vita **non verificati**.

### 10.6 Aperto

- **Lettura del 12 V principale:** la logica sta dietro il diodo, quindi è accesa solo se il 12 V c'è (salvo USB da banco). Pompa e relè ausiliari non hanno una lettura dedicata del `+12V_IN`; i 4 canali dell'ADS1115 e i 4 I/O del PCA9536 sono occupati. Il rischio è la diagnosi errata (corrente zero scambiata per "a secco"), non un danno. Da decidere se serve una lettura (partitore su un GPIO libero o canale dedicato).
- Dati di temperatura di I_R del TVS; stock LCSC di SMBJ18A e SS14 (C207065 del PTC: 1 930 pezzi da un risultato di ricerca, non verificato sulla pagina); resistore da 1 Ω in serie **escluso** (utente 2026-10-30): con sorgente ideale a 38 V la corrente nel TVS può superare I_PP, rischio accettato.
