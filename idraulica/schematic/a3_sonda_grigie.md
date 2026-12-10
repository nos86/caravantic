# A3 — Sonda di pieno del serbatoio delle acque grigie

Requisito: REQ-IF-011 (Open). Punto aperto: OPEN-14. Riferimento: schematico "Hydronic System" V1.0, foglio 1, riletto dal vivo il 2026-12-10. Gli ID `S-GRY-*` vengono dalla specifica congelata del 2026-11-18. **Tutto il dimensionamento poggia su ipotesi**: la sonda reale non è ancora stata misurata.

## 1. Che cosa sappiamo della sonda

Oggi la sonda di pieno è collegata al morsetto 13 ("WASTE WATER TANK") della centralina CBE DS300. Il manuale CBE la descrive solo come "sonda a viti SS/P", senza tensione, corrente o soglia. Tre discussioni su camperonline (fonti deboli, nessuna misura elettrica: [191904](https://www.camperonline.it/forum/tecnica/cellula-abitativa/sensori-serbatoio-acque-grigie-e-acqua-chiara/191904), [92224](https://www.camperonline.it/forum/tecnica/cellula-abitativa/sensore-grigie/92224), [174565](https://www.camperonline.it/forum/tecnica/accessori/led-rosso-acque-grigie-sempre-acceso/174565)) danno lo stesso quadro:
- **Come è fatta:** due viti, una delle quali descritta come d'ottone, avvitate orizzontalmente nel serbatoio all'altezza del troppo pieno, un filo per vite verso la centralina. Quando l'acqua le bagna chiude il circuito; staccando i fili la spia si spegne, quindi circuito aperto = vuoto. Un utente parla di una corrente "molto bassa".
- **Guasto più comune:** un falso "pieno" dovuto a una patina di grasso o amido sulle viti, anche a serbatoio vuoto.

Su questa base sono state fatte cinque ipotesi (S-GRY-01, tutte Assumed fino a OPEN-14):
1. **Sonda passiva:** due elettrodi isolati dalla massa che conducono attraverso l'acqua, senza elettronica. Funziona anche se fosse un contatto secco.
2. **Sonda spostata:** passa dal DS300 alla scheda, senza collegamenti in parallelo. In parallelo, l'eccitazione del DS300 si sommerebbe alla nostra.
3. **Resistenze attese:** bagnata ≲ 25 kΩ, asciutta ≫ 100 kΩ. La soglia è comunque regolabile in firmware.
4. **Lato servizi:** il cavo corre nell'abitacolo o sul lato della batteria servizi, non sul lato alternatore, quindi non vede il load dump.
5. **Eccitazione a impulsi in DC** con duty ≈ 1 %: corrosione ed elettrolisi trascurabili. Se le viti si sporcano, si può pensare a un'eccitazione a polarità alternata con due GPIO.

## 2. Il circuito: un partitore acceso solo per leggere (S-GRY-02)

Il principio è un partitore resistivo **eccitato a impulsi**. A riposo sulla sonda non c'è tensione; ogni 5 s il GPIO accende il partitore, l'ADC legge e il GPIO si rispegne.

```
WASTE_TANK_CMD (GP4) ── R2 10 kΩ ──┬── N ── R3 10 kΩ ── P1.1 (elettrodo A)
        │                          ├── R6 27 kΩ ── GND
     R7 100 kΩ                     ├── C1 100 nF ── GND
        │                          ├── D1 BAT54S (clamp verso 3V3 e GND)
       GND                         └── WASTE_TANK_SENSE → ADS1115 AIN3
                                   P1.2 (elettrodo B) ── R8 2,2 kΩ ── GND
```

Ogni componente ha un ruolo preciso:
- **R2** fissa la corrente di eccitazione e fa da ramo alto del partitore.
- **R6** porta il livello "asciutto" a ≈ 2,4 V invece di 3,3 V. Il valore nasce dal vecchio limite di 2,45 V dell'ADC dell'ESP32; con l'ADS1115 non sarebbe più necessario, ma è rimasto.
- **R3 e R8** proteggono dal campo. Un filo della sonda che tocca i 12 V (o 24 V per guasto) fa passare al massimo ≈ 2 mA verso il clamp; R8 protegge anche il ritorno dell'elettrodo B. R8 è un 0805: a 12 V dissipa ≈ 65 mW, oltre ≈ 16 V supera il proprio limite.
- **D1** (BAT54S, clone baocheng non verificato sul datasheet del costruttore) tiene il nodo fra massa e 3V3.
- **C1** filtra la lettura (τ ≈ 0,7 ms).
- **R7** tiene a massa il comando con l'MCU in reset.

**Connettore P1:** morsetto a vite KF2EDGR a 2 poli, passo 2,54 mm; pin 1 = elettrodo A, pin 2 = elettrodo B. La lettura va al canale **AIN3 dell'ADS1115** (U16), che deve lavorare con fondo scala **±4,096 V**: con il default di ±2,048 V il livello "asciutto" satura.

## 3. Livelli e soglie (S-GRY-03)

Il nodo vale N = 3,3 V · X / (R2 + X), con X = R6 ‖ (R3 + R_w + R8):

| Condizione | R_w | Tensione sul nodo |
|---|---|---|
| Asciutta, o cavo aperto | ∞ | **2,41 V** |
| Bagnata | 70 kΩ | 2,21 V |
| | 23,5 kΩ | **2,00 V** (soglia) |
| | 10 kΩ | 1,81 V |
| | 1 kΩ | 1,55 V |
| Elettrodi in corto | 0 | 1,51 V |
| Guasto: nodo a massa (cavo in corto verso massa) | — | < 0,5 V |

Il firmware distingue tre stati: sotto 0,5 V **guasto del cavo**; fra 0,5 e 2,0 V **pieno**; da 2,0 V in su **vuoto**. Usa un'isteresi di ±0,1 V e conferma su 3 letture consecutive. Le soglie sono parametri tarabili e il valore grezzo viene pubblicato in Home Assistant, così la soglia si può fissare sul pezzo reale. La corrente di eccitazione è di 0,18 mA al massimo, sotto gli 0,2 mA del requisito.

## 4. Tempi di lettura (S-GRY-04)

L'impulso dura **≈ 50 ms ogni 5 s** (duty ≈ 1 %, corrente media ≈ 1,8 µA). La durata nasce dall'ADC: l'ADS1115 alla velocità di default (128 SPS) impiega ≈ 8 ms per conversione, e la lettura di ESPHome non è sincronizzata con l'impulso. Si legge quindi a 860 SPS con qualche campione, oppure con una lettura singola comandata da script dopo l'attesa.

## 5. Stato sicuro (S-GRY-05)

Con GP4 flottante o in reset, R7 tiene il comando a massa e la sonda è a riposo, senza tensione. GP4 è un pin senza pull al reset. Su un pin con pull-up debole il nodo arriverebbe a ≈ 2,3 V e la sonda resterebbe eccitata in DC per tutto l'avvio (`../../hardware/schematic/a8_verifica_stato_reset.md`).

## 6. Limiti accettati

1. **Poco contrasto con acqua poco conduttiva.** Fra la soglia (2,0 V) e la sonda asciutta (2,41 V) ci sono solo 0,4 V. Se la sonda reale ha resistenze alte, si sposta la soglia dopo la misura, oppure in una revisione si toglie R6, visto che l'ADS1115 accetta fino a 3,3 V.
2. **Cavo interrotto = "vuoto".** Questo schema non distingue una sonda asciutta da un filo staccato.
3. **Sonda sporca o ossidata.** Lo sporco dà falsi "pieno", l'ossido falsi "vuoto". Lo confermano i forum; il rimedio è la pulizia delle viti.

## 7. Verifiche al banco

- [B] "Pieno" con la sonda immersa nell'acqua del serbatoio e "vuoto" con la sonda asciutta.
- [B] 24 V e −16 V continui sul connettore per 5 min senza danno.
- [B] Corrente di eccitazione ≤ 0,2 mA.

## 8. Aperti

- **OPEN-14, da misurare con il multimetro sul DS300 reale:** tensione a vuoto fra i due poli (DC o AC, polarità), corrente di corto, resistenza della sonda in aria, immersa e sporca.
- **Soglie del firmware:** da tarare dopo quella misura.
