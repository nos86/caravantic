# A4 — Serbatoio delle acque chiare: livello e temperatura

Requisiti: REQ-IF-003 (livello da sender 0–190 Ω, Confirmed), REQ-IF-004 (temperatura con DS18B20, Confirmed), REQ-SW-002. Punti aperti: OPEN-05 (scopo della temperatura), OPEN-15 (misure sul sender reale). Riferimento: schematico "Hydronic System" V1.0, fogli 1 e 4, riletto dal vivo il 2026-12-10. Gli ID `S-CLN-*` vengono dalla specifica congelata del 2026-11-18.

Due canali indipendenti su due connettori diversi: il livello su CN4 (2 poli) e la temperatura su U10 (3 poli).

## 1. Il livello (S-CLN-01)

### Che cosa si misura

Il sender è un galleggiante resistivo di tipo automotive, **0–190 Ω** verso massa (scelta dell'utente). Non si sa ancora se 0 Ω corrisponda a vuoto o a pieno, né se il sender abbia due fili o il corpo a massa (OPEN-15).

Ipotesi di lavoro (Assumed):
- resistenza fra due fili, segnale e ritorno;
- il sender tollera fino a ≈ 9,5 mA impulsati;
- i cavi restano nel volume abitativo, senza load dump.

### Perché una misura ratiometrica

Il problema di fondo è che l'eccitazione arriva da un GPIO: la sua tensione dipende dal pad, dalla temperatura e dal diodo in serie, ed è nota solo a ±0,3 V. Le prime versioni del circuito hanno cercato di renderla stabile:
1. un partitore semplice, dove ±0,1 V di eccitazione davano ±5 % del fondo scala;
2. un generatore di corrente a PNP con diodi di base, che derivava del ±15 % fra −10 e +60 °C;
3. uno specchio PNP accoppiato, con ≈ ±2 % simulato (`../sim/a4_livello/`).

Il 2026-10-17 l'utente ha scelto un approccio diverso: **non stabilizzare l'eccitazione, ma misurarla.** Un **INA219** (U4) legge insieme la corrente nel sender, sullo shunt di precisione, e la tensione ai suoi capi. Il rapporto dà la resistenza:

> R_s = V_bus · R_sh / V_shunt

e non dipende né dall'eccitazione né dal rail. Il dispositivo in più sta sul bus I²C già presente, e l'ADC1 dell'MCU resta libero.

### Il circuito

```
CLEAN_TANK_CMD (GP5) ── D7 1N4148WS ── R22 300 Ω ──┬── R23 3,9 Ω ±0,1 % ──┬── CN4.1 ── sender ── CN4.2 ── GND
        │                                         IN+ (U4.1)          IN− (U4.2)
     R24 100 kΩ                         INA219BIDCNT U4: VS = 3V3, A0 = A1 = GND (0x40), SDA/SCL sul bus comune
        │
       GND
```

Ruolo dei componenti:
- **R23 (shunt):** Yageo RT0805BRD073R9L, 3,9 Ω ±0,1 %, ±25 ppm/°C, scelto dall'utente. La sua tolleranza entra 1:1 nell'errore.
- **R22:** limita la corrente; la sua tolleranza non conta, perché il rapporto non dipende dall'eccitazione.
- **D7:** impedisce che un guasto sul filo del sender risalga nel GPIO (V_R 75 V).
- **R24:** tiene spenta l'eccitazione con l'MCU in reset.

L'INA219 è nella versione **B** (più precisa), package SOT-23-8 (DCN). È letto sul datasheet TI SBOS448G Rev. G.

**Connettore CN4:** morsetto a vite KF2EDGR a 2 poli, passo 2,54 mm; pin 1 = segnale (IN−), pin 2 = GND. Il requisito chiedeva un JST XH; l'utente ha accettato il morsetto (scostamento in `../frd.md` §5).

### Dimensionamento (S-CLN-03)

Il vincolo è il fondo scala dell'INA219 con PGA /1: V_shunt ≤ 40 mV (Tab. 7.5). Lo si verifica con il sender a 0 Ω e l'eccitazione massima. L'eccitazione efficace (3,3 V meno la caduta del pad e di D7) è un'ipotesi: 2,2…2,9 V, nominale 2,5 V.

| Eccitazione | Sender | Corrente | V_shunt | V_bus | Potenza nel sender |
|---|---|---|---|---|---|
| 2,9 V (max) | 0 Ω | 9,5 mA | **37,2 mV** (< 40) | 0 V | 0 |
| 2,5 V | 95 Ω | 6,3 mA | 24,4 mV | 0,60 V | 3,7 mW |
| 2,5 V | 190 Ω | 5,1 mA | 19,7 mV | 0,96 V | 4,9 mW |
| 2,2 V (min) | 190 Ω | 4,5 mA | 17,4 mV | 0,85 V | 3,8 mW |
| qualsiasi | aperto | 0 | 0 | = eccitazione | — |

- **Sender aperto:** si riconosce (corrente nulla, V_bus pari all'eccitazione).
- **Corto verso massa:** è indistinguibile da un sender a 0 Ω.
- **Risoluzione:** 4 mV su V_bus (≈ 0,3 % del fondo scala) e 10 µV su V_shunt.
- **Corrente nel sender:** al massimo 9,5 mA impulsati, con un duty ≈ 0,3 %.

**Impostazioni del firmware:**
- PGA /1, BRNG = 0;
- modo "shunt e bus, triggered" a 12 bit con 8 campioni: ≈ 8,6 ms in tutto, dentro un impulso di ≈ 15 ms ogni 5 s;
- power-down fra una misura e l'altra.

Nel calcolo si sottrae la corrente di bias dell'ingresso (≈ 20 µA tipici) e quella del partitore interno di V_bus. L'intensità del pad GP5 (`drive_strength` di ESPHome, default 20 mA) va confermata al banco: se a 190 Ω V_shunt scende troppo, si passa a 40 mA.

### Errore atteso (S-CLN-02)

Lo script `../sim/a4_livello/ina219_error.py` combina i limiti del datasheet. Senza taratura, sulla resistenza e in percentuale del fondo scala:

| Grado | 25 °C, p95 / peggiore | −25…85 °C, p95 / peggiore |
|---|---|---|
| A | 1,3 % / 2,1 % | 1,9 % / 3,1 % |
| **B (montato)** | **1,1 % / 1,6 %** | **1,5 % / 2,3 %** |

Dopo la taratura a tre punti (vuoto, metà, pieno) resta solo la deriva termica: l'obiettivo del requisito è **≤ ±5 % del fondo scala** con lettura monotona. L'offset dell'ADC del bus, non leggibile dal testo estratto del datasheet, si cancella con il punto a 0 Ω. La curva da resistenza a volume dipende dalla forma del serbatoio: per questo serve la taratura a punti.

### Guasti e stato sicuro (S-CLN-03, S-CLN-05)

**Nessuna rete di clamp sul nodo di campo.** La convenzione di progetto vorrebbe resistore serie e clamp. Qui un guasto a 24 V sul filo del sender porta IN+ e IN− a 24 V, entro i 26 V assoluti dell'INA219 (Tab. 7.1): margine 2 V, e nessuna tenuta per tensioni negative oltre −0,3 V. **L'utente ha accettato lo scostamento il 2026-10-17.** D7 blocca il ritorno verso il GPIO.

Con il GPIO in reset (GP5 non ha pull) R24 tiene spenta l'eccitazione e nel sender non passa corrente. Un bus I²C bloccato fa solo mancare la lettura.

## 2. La temperatura (S-CLN-04)

### Il sensore e il suo scopo

Il sensore è un **Maxim/ADI DS18B20** 1-Wire (scelta dell'utente del 2026-10-15), montato sul serbatoio e collegato con **tre fili**: VDD, DQ e GND. Il modo parassita a due fili è escluso, perché in conversione richiede un pull-up forte che ESPHome non gestisce. Lo scopo dichiarato è il monitoraggio e l'avviso antigelo in Home Assistant, senza azioni automatiche (Assumed, OPEN-05).

Dati del sensore, da una copia di terzi della Rev 4 (fonte debole-media, verificatore del 2026-10-15):
- VDD 3,0–5,5 V;
- ±0,5 °C da −10 a +85 °C;
- V_IL ≤ 0,8 V e V_IH ≥ 2,2 V;
- 750 ms per una conversione a 12 bit;
- −0,5…+6 V assoluti su ogni pin.

### Il circuito realizzato

Il circuito è il più semplice possibile:
- **DQ** va direttamente da U10.2 a **GP20**, con il pull-up **R53 da 4,7 kΩ** verso 3V3 lato MCU;
- **VDD** (U10.3) è collegato **direttamente al 3V3**;
- non ci sono resistore serie, clamp o condensatore dedicato.

**Connettore U10:** JST B3B-XH-A, passo 2,50 mm, **1 = GND, 2 = DQ, 3 = VDD**. Il cablaggio verso il sensore deve seguire questo ordine.

Il progetto iniziale prevedeva un resistore serie da 1 kΩ in 2512 e clamp sul DQ, per reggere 24 V di guasto. Lo schema realizzato li ha tolti: il segnale è più pulito (il livello basso è quello del GPIO, non 0,58 V), ma la protezione di campo non c'è più.

### I rischi accettati

- **VDD diretto dal 3V3** (decisione dell'utente del 2026-10-15). Un diodo in serie avrebbe portato VDD sotto i 3,0 V minimi; una resistenza non avrebbe retto. Un guasto oltre 3,6 V sul filo VDD retroalimenta il 3V3, e a 12 V distrugge il sensore. Il cavo è a tre fili dedicato, senza 12 V nello stesso cavo.
- **DQ senza protezione.** Un guasto oltre 3,6 V sul DQ arriva al GPIO e, attraverso i diodi di protezione del pad, al 3V3. L'utente ha accettato il rischio: la verifica "24 V su DQ" del requisito non è applicabile (`../frd.md` §5).
- **Cavo lungo.** Oltre ≈ 10 m il pull-up da 4,7 kΩ potrebbe non bastare; la nota applicativa Maxim non è stata letta.

## 3. Verifiche al banco

- [B] Livello monotono su tutta la corsa; errore ≤ ±5 % del fondo scala dopo la taratura a tre punti.
- [B] V_shunt a sender 0 Ω ≤ 40 mV (nominale ≈ 32 mV, massimo ≈ 37 mV) e ≈ 5 mA a 190 Ω, con il pad GP5 al drive di default.
- [B] DS18B20 rilevato e temperatura entro ±1 °C di un riferimento; lettura stabile con il cavo reale.

## 4. Aperti

- **OPEN-15, sender misurato sul pezzo:** resistenza a vuoto e a pieno (verso della caratteristica), due fili o corpo a massa, corrente tollerata, lunghezza del cavo. Se il ritorno passa per il telaio, la differenza di potenziale telaio–scheda entra nella misura.
- **OPEN-05:** scopo e range della temperatura, lunghezza del cavo.
- **Eccitazione reale del pad GP5:** dato dell'ESP32-C6 da leggere; le stime di 2,2…2,9 V vengono dall'S3.
- **Datasheet ufficiali del DS18B20:** da aprire prima di considerare chiusa la parte temperatura.
