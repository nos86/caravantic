# A10 — Alimentazioni della scheda idraulica

Requisiti: REQ-EL-001, REQ-EL-002, REQ-EL-014, REQ-EL-015 (alimentazione e protezione), REQ-EL-007 (consumo a riposo, Open, OPEN-08), REQ-SW-001, REQ-SW-002. Riferimento: schematico "Hydronic System" V1.0, foglio 1 (ingresso) e foglio 4 (buck), riletto dal vivo il 2026-12-10. Gli identificativi `S-PWR-*` sono quelli della specifica congelata del 2026-11-18, mantenuti perché citati nelle issue.

## 1. L'idea: proteggere la logica, non i carichi

La scheda vive sulla batteria servizi LFP, un bus condiviso con un inverter da 2000 W, l'MPPT e il DC-DC. È un ambiente con picchi di qualche decina di volt, possibili inversioni durante i lavori e, nello scenario peggiore, lo sgancio del BMS sotto carico (EL-015). Proteggere tutto, pompa e motori compresi, avrebbe richiesto componenti dimensionati per decine di ampere. Il 2026-10-30 l'utente ha deciso di **proteggere solo la logica** (EL-014): MCU, buck, sensori, bobine dei relè e reti di comando. I carichi restano sulla linea grezza e sono protetti dal fusibile esterno e dal firmware, che non attua nulla se non legge tensione sul rail.

Ne derivano due ingressi e tre reti di potenza:

- **`Vin`** (S-PWR-01, S-PWR-02) arriva da **P2** (morsetto 5,08 mm, pin 1 = +12 V, pin 2 = GND) con un fusibile **esterno**, dimensionato sulla pompa. Su `Vin` restano i carichi del 12 V principale: la pompa (P3.1, il ricircolo D3, il LED2 con R11), il contatto COM di **K1** (uscita "Enable Switch") e, come si è visto rileggendo lo schematico, anche il **collettore del TLP293 U2** che pilota il gate della pompa (§3).
- **`+12V`** è la rete della logica, ricavata da `Vin` attraverso la catena di protezione del §2. Alimenta il buck U17 (con C22, C23 e il partitore di EN R57/R59) e l'alimentazione dello switch di enabling su CN2.2.
- **`Vmot`** (S-PWR-07) è il rail degli attuatori: entra da **P4** ("Actuator Line Input", pin 1 = +, pin 2 = GND), a valle del fusibile da **10 A** e del relè globale della scheda elettrica. Alimenta la valvola (Q6/Q8 e la loro rete di gate), il relè K3 (bobina e contatti) e il suo pilota U6, il sense `SIG_ACT_RAIL` (R26) e il contatto COM di **K2**, quindi la telecamera dello scarico (EL-012). **Su `Vmot` non c'è nessuna protezione** (decisione utente del 2026-10-30): una sovratensione o un'inversione colpiscono carichi, D9/D13/D16, i P-MOSFET, la bobina di K3 con D8 (in inversione D8 e il corpo di Q4 chiudono un corto verso massa) e U6, finché il fusibile a monte non apre. È un rischio accettato.

La conseguenza più utile di questa divisione (S-PWR-08) è che **senza `Vin` la logica è spenta**, perché `+12V` deriva da `Vin`. Il firmware quindi non ha bisogno di leggere il 12 V principale: se gira, il 12 V c'è (decisione utente, S-AUX-08). Per `Vmot` invece serve una lettura, ed è l'ingresso opto `SIG_ACT_RAIL`.

## 2. La catena della logica: PTC, Schottky, TVS

```
P2.1 (Vin) ──┬──────────────────► pompa, D3, LED2, COM di K1, collettore di U2   (non protetti)
             └─[U18 PTC]─[D20 SS14]─┬─► +12V: buck U17, CN2.2 (switch di enabling)
                                    └─[D21 SMBJ18A]─► GND
```

L'**ordine è vincolante** (S-PWR-02): PTC, poi diodo, poi TVS. Il TVS a valle fa sì che la resistenza serie di PTC e diodo limiti la corrente che deve assorbire. È la stessa logica della catena della rev. 1 (`old/hardware/schematics/01-power-supply.md` §1.3), applicata al solo ramo della logica.

**Perché uno Schottky e non il P-MOSFET ideal-diode della rev. 1.** La rev. 1 lo usava sopra i 2 A. Qui la logica assorbe ≈ 0,35 A al massimo: la caduta di ≈ 0,5 V costa ≈ 0,18 W e si risparmiano gate, Zener e resistori. D20 è lo stesso SS14 di D17, quindi una sola riga di distinta. Lo Schottky blocca anche l'inversione: con −16 V in ingresso il TVS, che sta dopo il diodo, non la vede.

**Il PTC U18 — Littelfuse 1812L075/24DR (LCSC C207065).** Dati letti sul datasheet PolySwitch 1812L (rev. 01/10/23, copia ospitata dal CERN perché il sito Littelfuse rispondeva 403):
- I_hold 0,75 A a 20 °C, I_trip 1,50 A, V_max 24 V, I_max 100 A;
- R_min 0,110 Ω, R_1max 0,290 Ω, intervento in 0,20 s max a 8 A;
- derating di I_hold: ≈ 0,56 A a 60 °C (≈ 0,47 A a 70 °C, ≈ 0,36 A a 85 °C). L'estrazione del testo aveva le colonne sfalsate: la riga è attribuita per coerenza con la 1812L075.

Con ≈ 0,35 A di logica (S-PWR-10) il margine a 60 °C c'è. Il PTC protegge anche le piste se il TVS va in corto, perché il fusibile esterno è dimensionato per la pompa e non per la logica. La sua V_max di 24 V fissa il limite della sovratensione sostenuta che la scheda garantisce (vedi sotto, "Sgancio del BMS").

**Caduta serie (S-PWR-10).** PTC ≤ 0,10 V (0,29 Ω × 0,35 A) più SS14 ≤ 0,5 V: con 12 V in ingresso la logica vede almeno ≈ 11,4 V. Il buck non ne risente; il gate della pompa, che dipende da `Vin` e non da `+12V` (§3), non ne è toccato.

**Il TVS D21 — SMBJ18A.** Dati confermati da due fonti indipendenti dei costruttori, lette sui PDF il 2026-10-30, Littelfuse SMBJ (rev. 06/03/20) e Vishay SMBJ5.0A–188A (doc. 88392, rev. 09-Jan-2024):
- V_WM 18 V; V_BR 20,0…22,1 V a 1 mA; I_R ≤ 1 µA a 18 V;
- I_PP 20,6 A (Littelfuse) / 20,5 A (Vishay); P_PPM 600 W;
- V_F < 3,5 V a 50 A, I_FSM 100 A, R_θJA 100 °C/W;
- **V_C 29,2 V a 20,6 A**: questo valore viene solo da Littelfuse, perché la tabella Vishay estratta aveva le righe interlacciate.

Lo standoff di 18 V basta per i 16 V continui di EL-001; un TVS più alto lascerebbe troppo poco margine al buck, che regge 36 V operativi e 38 V assoluti. Con V_C = 29,2 V il margine è di 6,8 V sui 36 V (S-PWR-03).
- Con una sorgente ideale a 38 V la corrente nel TVS può superare I_PP (stima mia ≈ 20…30 A) e V_C salire a ≈ 30…32 V, ancora sotto i 36 V.
- Con una linea reale (≥ 0,5 Ω) la corrente resta sotto 20 A.
- Il resistore da 1 Ω in serie al TVS che avrebbe tolto questo dubbio è stato **escluso dall'utente** il 2026-10-30. È un rischio accettato.

**Sgancio del BMS (S-PWR-09, EL-015).** L'impulso di apertura, fino a ≈ 38 V per qualche millisecondo, è coperto dal TVS. La sovratensione sostenuta con la batteria scollegata e le sorgenti ancora attive è garantita fino a **24 V**, il V_max del PTC, e solo per la logica (decisione utente). Oltre non è garantita. Il PTC può scattare e riarmarsi; al ritorno di 12–14,6 V la scheda riparte da sola.

## 3. Il pilota della pompa è su `Vin` (scostamento)

EL-014 metteva il pilota di gate della pompa nella logica protetta. Nello schematico il collettore del TLP293 U2 è collegato a **`Vin`**, a monte del PTC. Funzionalmente va bene: a riposo il gate è scaricato da R15, in conduzione D5 lo clampa a 12 V, e il gate vede la tensione piena della batteria senza la caduta della catena. Però U2 vede i picchi della linea non filtrati e l'inversione di polarità. Lo scostamento non era stato dichiarato: è registrato come **Open** in `../frd.md` §5.

## 4. Il buck 12 → 5 V (S-PWR-04)

Il 5 V serve soprattutto al **pin 5V del modulo ESP32-C6-Zero**, che ne ricava il 3V3 con il proprio LDO, più GPS, transceiver CAN, INA180 e bobine di K1/K2. L'utente ha scelto il **TI TPS560430XDBVR** (U17) il 2026-10-26. Dati dal datasheet SLVSE22B rev. B (giugno 2018), letto in parte dal verificatore sul testo estratto, quindi **mono-fonte**:
- versione X a 1,1 MHz in PFM, uscita regolabile con V_REF 1,000 V ±1,5 %;
- 600 mA continui, limite di picco high-side 0,8 / 1,1 / 1,4 A;
- V_IN 4…36 V operativi, **38 V assoluti**; t_ON min 60 ns;
- I_Q 80 µA tipici; UVLO interno 3,55 / 3,75 / 4,00 V.

**Come è fatto:**
- **Uscita e partitore.** L'uscita passa per un diodo in serie, **D17 SS14**, e il partitore di FB (R58 95,3 kΩ / R60 22,1 kΩ) legge il nodo **a monte** del diodo: 5,31 V nominali, 5,15…5,48 V con le tolleranze. Il diodo serve a evitare che, con l'USB inserita e il 12 V assente, il 5 V dell'host rientri nel buck attraverso il body diode del MOSFET high-side e alimenti al contrario la rete 12 V. Il rail `+5V` vale quindi il nodo meno la caduta di D17: **≈ 4,7…5,1 V** (V_F dello SS14 0,30…0,47 V, valori non verificati a bassa corrente).
- **Condensatori di uscita.** C24 (22 µF) sta sul nodo L1–D17 e chiude l'anello di regolazione, che senza di esso leggerebbe un nodo non filtrato. C25 (22 µF) sta a valle di D17 e sostiene i burst di trasmissione Wi-Fi. Il minimo di TI è ≈ 8,3 µF *effettivi*: con un 0805 da 22 µF polarizzato a 5,3 V la capacità reale va verificata sulla curva del costruttore.
- **Induttore e ingresso.** L1 è da **18 µH** (TI Table 1): ondulazione 171 mA a 14,6 V e 229 mA a 36 V, picco ≈ 0,55 A sotto gli 0,8 A minimi del limite. In ingresso ci sono C22 (4,7 µF) e C23 (100 nF); C21 (100 nF) è il condensatore di bootstrap.
- **Abilitazione.** EN è un partitore R57 953 kΩ / R59 332 kΩ (V_EN = 0,258 × V_IN): il buck parte fra 4,3 e 5,3 V e, con l'USB senza 12 V, EN resta a 0 V.

**Punti aperti su questo stadio** (dalla revisione dei package del 2026-12-10):
- **L1 (YWIF2012-180K):** l'induttore è sottodimensionato in corrente (issue #6).
- **C22:** è da 25 V, poco sopra il clamp del TVS a 29,2 V, e perde capacità con la tensione (issue #8).
- **C24/C25:** sono 6,3 V X5R a 5,3 V (issue #9).

## 5. Il 3V3 viene dal modulo (S-PWR-05)

Sulla scheda non c'è un regolatore a 3,3 V. Il 3V3 è l'uscita dell'LDO del modulo U12, un ME6217C33M5G da 800 mA secondo la pagina Waveshare (fonte debole; il datasheet dell'LDO non è stato letto). Il modulo ha già un diodo B5819WS fra il VBUS dell'USB e il pad 5V, letto come simbolo sullo schema Waveshare e da verificare con il multimetro: l'USB quindi non riceve corrente dal buck.

## 6. Quanta corrente serve (S-PWR-06)

Fonti: datasheet ESP32-C6 v1.5 (Tab. 5-7…5-11: TX Wi-Fi 354 mA, TX 802.15.4 a 20 dBm 305 mA, RX 74 mA, modem-sleep 17–28 mA); u-blox NEO-6 GPS.G6-HW-09005 (acquisizione 47 mA, picco 67 mA a 3,6 V); TCAN1042HV (`../components.md`); INA180 300 µA max. LSM6DSOX, MMC5983MA e ADS1115 sono valori di ordine di grandezza, irrilevanti sul totale.

| Carico sul `+5V` | Tipico (modem-sleep / Zigbee in ascolto) | Picco |
|---|---|---|
| Modulo U12 (C6, più tutto il 3V3: IMU, magnetometro, INA219, ADS1115, PCA9536, DS18B20, pull-up degli opto, impulso del livello 8 mA / 10 ms) | ≈ 32 / ≈ 104 mA | ≈ 366 mA (Wi-Fi TX) |
| GPS GY-NEO6MV2 su U9.1 (chip più LED e LDO del modulo, stima) | ≈ 50 mA | ≈ 80 mA |
| TCAN1042HV, VCC: 1,5…2,5 mA recessivo, 40…70 mA dominante su 60 Ω | ≈ 3 mA | 70 mA |
| 3 × INA180 | ≤ 1 mA | ≤ 1 mA |
| **Totale senza relè** | **≈ 86 / ≈ 160 mA** | **≈ 0,52 A** |
| Bobine di K1 e K2 (G6K-2F-Y DC5) più LED1/LED3, entrambe eccitate | ≈ 70–80 mA (stima: datasheet della bobina non letto) | |
| **Totale con i relè** | | **≈ 0,60 A** |

I 0,52 A sono un caso estremo: trasmissione Wi-Fi, GPS in acquisizione e bus CAN dominante nello stesso istante. Con le due bobine eccitate si arriva a **≈ 0,60 A, al limite dei 600 mA continui del buck**: va misurato (punto residuo R2 in `../frd.md`). Dal 12 V, con un rendimento assunto di 0,85: ≈ 40 / ≈ 80 mA a regime e ≈ 260 mA al picco. Le perdite al picco sono ≈ 0,41 W nel buck, ≈ 0,24 W in D17 e ≈ 0,55 W nell'LDO del modulo.

**Margine del transceiver CAN.** Il TCAN1042HV vuole VCC ≥ 4,5 V. Nel caso peggiore il nodo è a 5,15 V e D17 cade 0,5 V, quindi il VCC è ≈ 4,65 V: il margine è di 0,15 V prima di ondulazione e cadute di pista. Se la misura su TP7 lo conferma stretto, basta alzare R58 a ≈ 100 kΩ, che porta il rail a 5,0…5,4 V entro i 5,5 V degli INA180.

**INA180 a 5 V e non a 3,3 V.** Funzionerebbero anche a 3,3 V, perché il range è 2,7–5,5 V. Il guadagno però è garantito solo a 5 V e lo swing utile si ridurrebbe. Con il 5 V già presente per il modulo, non c'è motivo di spostarli.

## 7. Verifiche al banco

- [B] −16 V per 5 min sull'ingresso: la logica non assorbe e riparte.
- [B] V_C misurato sul pin VIN del buck con l'impulso di prova: ≤ 36 V.
- [B] 16 V continui: il TVS non conduce.
- [B] Impulso 38 V/ms sull'ingresso: la logica resta integra.
- [B] Bus a 0 V per ≥ 5 s con la pompa attiva: all'avvio pompa, valvola e relè sono spenti.
- [B] TP7 (`+5V`) durante una trasmissione CAN con Wi-Fi attivo: ≥ 4,5 V.
- [B] `+5V` con K1 e K2 eccitati.
- [B] Continuità e caduta fra VBUS e pad 5V del modulo (diodo B5819WS).

## 8. Aperti

- **Consumo a riposo** (EL-007, OPEN-08): dipende dal modo Zigbee e dal fatto che la scheda resti sempre alimentata. Stima della logica ≈ 40–80 mA dal 12 V.
- **Pilota della pompa su `Vin`** (§3): da decidere se accettarlo.
- **Dati da leggere:**
  - datasheet dell'LDO ME6217 (corrente reale e dissipazione al picco);
  - schema reale del GY-NEO6MV2 (LDO, accettazione dei 5 V);
  - corrente di bobina del G6K-2F-Y DC5;
  - efficienza del TPS560430X a 12 V / 5 V;
  - dati in temperatura di I_R del TVS;
  - SS14 a bassa corrente.
- **Reset dell'ESP all'avvio della pompa** (issue #7): in alcuni casi lo spunto della pompa sul `Vin` fa cadere la logica. Proposta: un filtro dopo il diodo D20 sulla rete `+12V`.
- **Issue di componente:** #6 (L1), #8 (C22), #9 (C24/C25).
