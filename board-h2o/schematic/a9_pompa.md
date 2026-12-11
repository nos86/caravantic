# A9 — Pompa acqua 12 V: interruttore low-side e misura di corrente

Requisiti: REQ-EL-010 (pilotaggio on/off), REQ-EL-011 (misura di corrente), REQ-EL-013 (abilitazione dallo switch), REQ-SW-002 (stato sicuro). Tutti **Assumed** finché la pompa reale non viene misurata (NEW-1). Registro componenti: [`../components.md`](../components.md). Riferimento: schematico "Hydronic System" V1.0, foglio 1, riletto dal vivo il 2026-12-10. Gli ID `S-PMP-*` vengono dalla specifica congelata del 2026-11-18.

## 1. Cosa sappiamo della pompa, e cosa no

La pompa dell'acqua è entrata nella scheda il 2026-10-26, quando l'utente ha diviso il progetto in due PCB. Non è ancora stata identificata né misurata: tipo, corrente di regime, spunto, stallo, corrente a secco e presenza di un pressostato interno sono tutti da rilevare (NEW-1). La scheda è stata quindi dimensionata su un **caso di progetto** dichiarato come ipotesi (S-PMP-03):
- pompa 12 V DC a spazzole;
- I_run ≤ 5 A e stallo ≤ 8 A, a 10–14,6 V con picchi di rail fino a ≈ 38 V;
- comando solo on/off;
- fusibile esterno a monte di P2.

Se la pompa reale supera gli 8 A vanno rivisti shunt, MOSFET, D3 e connettori.

Per non inventare un circuito nuovo si è riusata la famiglia già progettata per il pistone: interruttore low-side a N-MOSFET, gate pilotato da un fotoaccoppiatore, misura su shunt con INA180.

## 2. L'interruttore (S-PMP-01, S-PMP-02)

```
P2.1 / P3.1 ── Vin ──┬── pompa (P3.1 → P3.2) ── drain Q2
                     ├── D3 SS56 (catodo su Vin, anodo sul drain)
                     ├── U2.4 (collettore del TLP293)
                     └── R11 4,7 kΩ ── LED2 ── drain Q2

OUT_PUMP_ENA (GP14) ── R13 1 kΩ ── LED di U2 ── GND
U2.3 (emettitore) ── R14 1 kΩ ── gate Q2 ; R15 47 kΩ e D5 BZT52C12S fra gate e source
source Q2 ── R20 5 mΩ ── GND
```

**Il MOSFET Q2** è un NCE6050KA in TO-252. Dal datasheet v2.0, già registrato: R_DS(on) ≤ 20 mΩ a 10 V e 25 °C, T_J max 175 °C, R_θJC 1,8 °C/W; la R_θJA non è dichiarata. Sta sul ritorno della pompa: il carico resta sempre collegato a `Vin` e la scheda interrompe il polo negativo.

**Il pilota del gate.** Il GPIO accende il LED del TLP293 U2 (rank GB) attraverso R13. Il fototransistor porta il gate verso la tensione del suo collettore. In conduzione il gate arriva a ≈ 9,5 V con il rail a 10 V e a ≈ 11,4 V a 12 V. Oltre i 14 V lo Zener D5 lo limita a 12–12,6 V, ben dentro i ±20 V del MOSFET. Il fotoaccoppiatore separa il riferimento del GPIO dal gate e regge la tensione della linea, quindi non serve un traslatore di livello dedicato.

Il collettore di U2 è collegato a **`Vin`**, cioè a monte della catena di protezione della logica, e non a `+12V` come prevedeva EL-014. Funziona, ma U2 vede la linea grezza: lo scostamento è registrato come Open in `../frd.md` §5 e in `a10_budget_alimentazione.md` §3. Con il rank GB la corrente continua in D5 con il rail ≥ 14 V può arrivare a ≈ 12 mA (≈ 150 mW, stima). È al limite del package SOD-323 a 60 °C e va verificata al banco.

**Solo on/off.** Allo spegnimento il gate si scarica solo attraverso R15: τ = R15·C_iss ≈ 125 µs, 300–400 µs con l'effetto Miller. Per un comando on/off va bene. In PWM il MOSFET resterebbe troppo a lungo in zona lineare: servirebbe un driver di gate.

**Ricircolo e indicazione.** D3 (SS56, SMA) richiude la corrente della pompa allo spegnimento e ferma il drain a ≈ V_rail + 1 V. LED2 con R11 (0805) è acceso quando Q2 conduce: 1,7–3 mA, che sullo shunt pesano ≈ 3 mA equivalenti, trascurabili.

**I connettori.** P2 (2 poli, 5,08 mm) e P3.1 sono la stessa rete `Vin`: P2 è l'ingresso di alimentazione della scheda. P3 porta la pompa: pin 1 = +, pin 2 = ritorno sul drain. Non c'è un condensatore antidisturbo sui morsetti P3; si valuterà con la pompa reale. La portata dei morsetti DB2ERC 5,08 mm non è verificata sul datasheet (punto residuo R3).

## 3. La misura di corrente (S-PMP-04)

Lo shunt **R20** (5 mΩ, 2512, RALEC LR2512-22R005F4) sta fra il source di Q2 e massa. L'INA180A2 **U3** (guadagno 50, alimentato a `+5V`, clone LX) ne legge la tensione attraverso un filtro differenziale R16/R19 da 10 Ω con C3 da 100 nF.

I 10 Ω non sono casuali. TI (SBOS741H §9.1.3) chiede R_F ≤ 10 Ω per lato, perché le resistenze in serie agli ingressi si dividono con la resistenza interna dell'INA180 e riducono il guadagno. Con i 100 Ω della prima versione l'errore era −8,3 %; con 10 Ω è ≈ 0,9 %.

L'uscita passa per R17 (1 kΩ), C4 (100 nF) e lo Zener D6 da 3,3 V e arriva al canale **AIN2 dell'ADS1115** U16.

| Corrente | Uscita (≈ 0,248 V/A) |
|---|---|
| 5 A | 1,24 V |
| 8 A | 1,98 V |
| 9,8 A | ≈ 2,43 V (fondo scala di progetto) |

La risoluzione dell'ADC è ≈ 0,5 mA per LSB. Il limite vero è l'offset dell'INA180 (±150 µV a 5 V, cioè ≈ 30 mA sullo shunt), da togliere con lo zero in calibrazione: **sotto ≈ 30–50 mA la lettura non è affidabile**. L'INA180A2 è un clone (LX): guadagno e offset vanno calibrati. È importante usare la versione **A** dell'INA180, perché la B ha una piedinatura diversa.

**Il collegamento Kelvin non è rispettato sul PCB.** La regola di progetto vuole che l'INA180 legga lo shunt dai suoi due pad, mai riferito alla massa di potenza. Nel routing della rev. 1 l'ingresso negativo (R16) va invece sulla massa locale di U3 e non sul pad di massa di R20. La caduta sul rame di ritorno, percorso anche dalle correnti degli altri carichi, entra nella misura: con la pompa accesa il canale del pistone legge una corrente che non esiste (**issue #5**, con la riparazione a filo per la scheda attuale).

## 4. Protezioni e logica del firmware (S-PMP-05, S-PMP-07)

Sulla scheda **non c'è un limite di corrente hardware**. Lo spegnimento per sovracorrente e la protezione a secco, cioè lo spegnimento quando la corrente cala perché la pompa gira senz'acqua, sono affidati al firmware, con soglie da impostare dopo aver misurato la pompa. Il guasto franco lo copre il fusibile esterno su P2. È la stessa scelta accettata per il pistone il 2026-10-22: niente limitatori hardware, controllo firmware più fusibile.

Il firmware **accende la pompa solo con lo switch di enabling attivo** (`SIG_ENA_SW`, letto su GP15, decisione utente). È un'abilitazione software, non un interblocco hardware.

## 5. Stato sicuro (S-PMP-06)

Con il GPIO flottante, l'MCU in reset o spenta, il LED di U2 è spento, il fototransistor non conduce e R15 scarica il gate: **la pompa è spenta per sola rete passiva**. `OUT_PUMP_ENA` sta su GP14, un pin senza pull al reset.

## 6. Temperatura del MOSFET: il punto debole del PCB

Con R_DS(on) a caldo ≈ 34 mΩ (20 mΩ × 1,7, ipotesi) Q2 dissipa ≈ 0,85 W a 5 A e ≈ 1,7 W a 7 A. La specifica stimava la temperatura a 60 °C di ambiente **con almeno 6 cm² di rame sotto il drain**: ≈ 94–113 °C a 5 A e 127–163 °C a 7 A (S-PMP-03).

Il PCB realizzato ha sul drain solo la piazzola della linguetta (≈ 0,36 cm²) e piste da 1,27 mm. Con una R_θJA tipica da piazzola minima (80–100 °C/W, valore generico) la giunzione arriverebbe a ≈ 128–145 °C già a 5 A di regime. È documentato nell'**issue #12**; la larghezza delle piste di potenza è nell'**issue #13**. Fino alla prossima revisione del PCB serve una misura della temperatura del case al banco, eventualmente con un dissipatore incollato sulla linguetta.

## 7. Verifiche al banco

- [B] Pompa spenta con GPIO flottante, in reset e a MCU spenta.
- [B] V_GS ≥ 9 V con rail a 10 V e ≤ 13 V con rail a 16 V.
- [B] T_J stimata dalla temperatura del case < 125 °C a 60 °C ambiente, alla corrente di regime misurata.
- [B] Spegnimento senza V_DS oltre 40 V con il carico induttivo reale.
- [B] Errore ≤ ±0,1 A su 0–8 A dopo calibrazione, contro un amperometro di riferimento.
- [B] Calo di corrente a secco distinguibile dal regime con la pompa reale.
- [B] Uscita dell'INA180 ≤ 3,3 V con pompa in stallo.

## 8. Aperti

- **Misure sulla pompa reale** (NEW-1): modello, correnti a vuoto, regime, spunto, stallo e a secco, pressostato, fusibile.
- **Soglie del firmware**, da impostare solo dopo la misura.
- **Rame sul drain e piste di potenza:** issue #12 e #13.
- **Corrente in D5 con il rank GB** (§2) e collettore di U2 su `Vin`.
- **Portata dei morsetti P2/P3** (R3).
- **Riferimento dell'INA180 non Kelvin** (§3, issue #5): rework a filo e nuovo zero dei canali.
