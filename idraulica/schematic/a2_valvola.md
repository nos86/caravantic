# A2 — Valvola motorizzata di scarico delle acque chiare

Requisiti: REQ-EL-003 (pilotaggio della valvola con misura di corrente), REQ-SW-002 (stato sicuro). Registro componenti: [`../components.md`](../components.md), sezione "Stadio valvola (EL-003)". Riferimento: schematico "Hydronic System" V1.0, foglio 3, riletto dal vivo il 2026-12-10. Gli ID `S-VLV-*` vengono dalla specifica congelata del 2026-11-18.

## 1. La valvola e come si comanda (S-VLV-01)

La valvola scelta dall'utente è una U.S. Solid 1/2" a sfera, 9–24 V, a **tre fili con finecorsa interni**, normalmente chiusa. Il costruttore non dichiara la corrente a 12 V ("max 2 W"; un rivenditore parla di ≤ 500 mA senza dire a quale tensione).

Il cablaggio viene dallo schema della scheda del prodotto fornito dall'utente, una fonte debole da verificare con il multimetro (OPEN-04):
- **nero** = comune verso massa;
- **rosso** portato a + = apre;
- **blu** portato a + = chiude.

Va alimentato un filo alla volta. I finecorsa interni tolgono corrente al motore a fine manovra, e una valvola a tre fili mantiene la posizione senza alimentazione: quindi non c'è una chiusura di sicurezza se manca corrente.

Da qui viene la topologia: **due interruttori high-side**, uno per il rosso e uno per il blu, con il nero sempre a massa attraverso lo shunt di misura. Un ponte H non serve, perché il motore non va mai invertito dalla scheda: lo fa la valvola, a seconda del filo alimentato.

Il **caso di progetto** (S-VLV-05, Assumed) è 0,5 A in marcia e 2 A di picco o stallo, a 10–14,6 V, per al massimo 10 s di manovra.

## 2. Gli interruttori (S-VLV-02, S-VLV-03)

Ogni canale è un **P-MOSFET con il source su `Vmot`**, pilotato da un BSS138 che porta a massa il suo gate:

| Funzione | Canale rosso (apre) | Canale blu (chiude) |
|---|---|---|
| P-MOSFET high-side (HXY DMP4065S-7-HXY, SOT-23) | Q6 | Q8 |
| Pilota (BSS138) | Q7 | Q9 |
| Serie dal GPIO / pull-down del pilota | R39 1 kΩ / R40 47 kΩ | R49 1 kΩ / R51 47 kΩ |
| Partitore di gate: verso il pilota / gate-source | R38 2,2 kΩ / R37 10 kΩ | R46 2,2 kΩ / R44 10 kΩ |
| Clamp V_GS | D12 BZT52C12S | D14 BZT52C12S |
| Ricircolo (anodo a massa) | D13 SS56 | D16 SS56 |
| Indicatore | LED6 + R41 4,7 kΩ | LED7 + R42 4,7 kΩ |
| Comando | `OUT_VALVE_OPEN` (GP0) | `OUT_VALVE_CLOSE` (GP1) |

**Perché il partitore 10 k / 2,2 k.** Quando il pilota conduce, il gate scende a −V_mot × 10/12,2: −9,8 V a 12 V, −8,2 V a 10 V, −11,8 V a 14,4 V. È abbastanza per accendere bene il P-MOSFET senza superare i ±20 V del gate; gli Zener D12/D14 limitano V_GS a −12 V durante i transitori. Il divisore assorbe ≈ 1 mA per canale acceso.

**Perché un clone HXY.** La scelta è dell'utente. I dati di Q6/Q8 vengono solo dal listino LCSC: R_DS(on) < 85 mΩ a −10 V e < 120 mΩ a −4,5 V, V_DSS −40 V. Il PDF HXY non è stato letto: V_GSS, R_θJA e SOA vanno verificati in un collaudo in ingresso. Anche il footprint di Q6/Q8 (SOT-23 passo 1,83 mm) è diverso da quello dei BSS138: pad e piedinatura G-S-D vanno controllati sul datasheet.

**Interblocco solo software.** Rosso e blu non devono mai essere accesi insieme, e fra due comandi opposti serve una pausa. Queste regole sono solo nel firmware. Accenderli insieme non crea un cortocircuito: si alimentano entrambi i fili di comando della valvola. Per questo l'interblocco hardware non è stato ritenuto necessario. La fine corsa si rileva dal calo di corrente, con un timeout di manovra.

Il rail `Vmot` arriva da P4 ed è condiviso con il pistone (S-PWR-07 in `a10`): fusibile esterno da 10 A, nessuna protezione sulla scheda. Una sovratensione su `Vmot` arriva direttamente a Q6/Q8, che reggono −40 V.

## 3. La misura di corrente (S-VLV-04)

Il nero torna a massa attraverso **tre shunt da 5 mΩ in serie** (R45, R47, R50, 2512, RALEC) per un totale di **15 mΩ**: lo stesso part number del pistone e della pompa, invece di un valore dedicato. Anche la corrente di ricircolo, che passa per D13/D16 con l'anodo a massa, attraversa lo shunt, mentre quella dei LED no.

L'INA180A2 **U8** (G = 50, `+5V`) legge lo shunt con un filtro R43/R52 da 10 Ω e C10 da 100 nF. L'uscita passa per R48 1 kΩ, C11 100 nF e lo Zener D15 da 3,3 V e arriva al canale **AIN1** dell'ADS1115. La sensibilità è ≈ 0,743 V/A:

| Corrente | Uscita |
|---|---|
| 0,5 A (marcia) | ≈ 0,37 V |
| 2 A (stallo assunto) | ≈ 1,49 V |
| 2,5 A (fondo scala richiesto) | ≈ 1,86 V |

La risoluzione è di 0,17 mA per LSB; l'offset dell'INA180 vale ≈ ±10 mA. Sotto ≈ 0,5 V di uscita (≈ 0,67 A) il datasheet non garantisce il guadagno, e la corrente di marcia ricade proprio lì: lo zero e il guadagno vanno calibrati in firmware.

## 4. Stato sicuro (S-VLV-06)

Con GP0/GP1 flottanti, in reset o a MCU spenta:
- R40/R51 tengono spenti Q7/Q9;
- senza pilota, R37/R44 portano il gate al source;
- Q6/Q8 sono spenti e **la valvola è ferma** per sola rete passiva.

GP0 e GP1 sono pin senza pull al reset. Su un pin con pull-up debole il gate del pilota salirebbe a ≈ 1,7 V e la valvola si muoverebbe all'avvio (`../../hardware/schematic/a8_verifica_stato_reset.md`).

## 5. Il connettore (S-VLV-07)

**CN5**, morsetto a 3 poli passo 5,08 mm: **1 = rosso (Q6), 2 = blu (Q8), 3 = nero (ritorno sullo shunt)**. L'ordine va riportato in serigrafia.

## 6. Temperatura di Q6/Q8 (S-VLV-05)

In marcia Q6/Q8 dissipano ≈ 0,03 W. Nello stallo assunto di 2 A dissipano ≈ 0,5 W. Con la R_θJA del DMP4065S originale Diodes su rame minimo (171 °C/W) la giunzione arriva a ≈ 147 °C a 60 °C di ambiente, a ridosso dei 150 °C. Il caso di progetto regge quindi solo per stalli brevi; altrimenti serve almeno 1 in² di rame sotto Q6/Q8. Il PCB realizzato ha sul drain solo la piazzola SOT-23 e una pista da 1,27 mm.

## 7. Verifiche al banco

- [B] Fondo scala ≥ 2,5 A e risoluzione ≤ 20 mA.
- [B] Valvola ferma con GPIO flottante e in reset.
- [B] Corrente a vuoto, sotto carico e in stallo a 10 V e 12 V; comportamento ai finecorsa e in mancanza di alimentazione, misurati sul pezzo.

## 8. Aperti

- **Cablaggio interno della valvola** (OPEN-04): il filo spento è tenuto verso massa solo dal LED con 4,7 kΩ. Se il lato spento risale verso `Vmot` attraverso il motore o i finecorsa, servirebbe un N-MOSFET di pull-down per filo.
- **Correnti reali della valvola** (OPEN-04).
- **Q6/Q8:** dati del datasheet HXY e collaudo in ingresso; tenuta dello SS56 a 2 A.
- **Layout:** IN+ e IN− dell'INA180 vanno presi dai pad degli shunt (Kelvin). Sulla pompa e sul pistone questa regola non è rispettata (issue #5); per la valvola è da verificare.
