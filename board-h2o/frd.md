# Caravantic — scheda idraulica: requisiti

Status: **rev. 1 realizzata** (2026-12-10) · Derivato da [`../docs/frd.md`](../docs/frd.md) con la divisione in due PCB del 2026-10-26. Contesto, requisiti comuni, riuso da `old/` e storico delle revisioni restano nel FRD comune. Scheda sorella: [`../board-thunder/frd.md`](../board-thunder/frd.md).

## Come leggere questo documento

Questo documento ha due compiti:
- dire **che cosa la scheda deve fare** (i `REQ-*`, normativi);
- per la rev. 1, dire **come lo fa e dove si discosta** (la §5).

Il **riferimento della rev. 1** è:
- lo schematico EasyEDA "Hydronic System" V1.0, cioè il PDF del 2026-11-04 in questa cartella, riletto dal vivo con l'MCP il 2026-12-10, con gli stessi componenti, valori e collegamenti;
- la distinta del 2026-11-05;
- il pick&place del 2026-11-06.

La specifica congelata del 2026-11-18 è stata fusa in questo documento e nei fogli di `schematic/`; i suoi identificativi `S-*` compaiono nel testo come riferimento.

Ogni circuito ha un foglio che spiega le scelte:

| Foglio | Contenuto |
|---|---|
| [`schematic/a10_budget_alimentazione.md`](schematic/a10_budget_alimentazione.md) | ingresso 12 V, protezione della logica, buck 5 V, budget (S-PWR) |
| [`schematic/a8_mappa_pin.md`](schematic/a8_mappa_pin.md) | MCU, mappa pin, expander, ADC, bus I²C |
| [`schematic/a9_pompa.md`](schematic/a9_pompa.md) | pompa (S-PMP) |
| [`schematic/a2_valvola.md`](schematic/a2_valvola.md) | valvola delle acque chiare (S-VLV) |
| [`schematic/a4_serbatoio_chiare.md`](schematic/a4_serbatoio_chiare.md) | livello e temperatura delle chiare (S-CLN) |
| [`schematic/a3_sonda_grigie.md`](schematic/a3_sonda_grigie.md) | sonda di pieno delle grigie (S-GRY) |
| [`schematic/a7_imu_magnetometro.md`](schematic/a7_imu_magnetometro.md) | IMU, magnetometro, GPS (S-IMU, S-GPS) |

Il pistone, le uscite ausiliarie e il CAN non hanno un foglio proprio: la loro realizzazione è descritta sotto i rispettivi requisiti (EL-004, EL-012/013/016, IF-013).

**Stati:**
- *Confirmed* = deciso dall'utente;
- *Assumed* = ipotesi da confermare;
- *Open* = non risolto.

Le prove marcate **[B]** si fanno al banco o sul pezzo reale.

### Perimetro e architettura

Il perimetro (Confirmed, utente 2026-10-26) comprende acque chiare, acque grigie, pompa e motori di scarico (valvola e pistone). Il 2026-10-26 sono stati aggiunti IMU, magnetometro e GPS, e il 2026-10-28 il CAN.

La scheda è alimentata dalla batteria servizi LFP (12–14,6 V). Un ESP32-C6-Zero (U12) la integra in Home Assistant; non c'è un collegamento diretto con la scheda elettrica (REQ-SW-001). Lo schematico ha quattro fogli:
1. ingresso 12 V, pompa, sonda grigie, livello chiare, uscite ausiliarie e ingressi opto;
2. pistone;
3. valvola;
4. MCU, buck 5 V, expander, ADC, CAN, GPS, IMU, magnetometro e 1-Wire.

Le scelte che attraversano tutta la scheda sono tre:
- **Si protegge la logica, non i carichi** (EL-014). I carichi stanno sulla linea grezza `Vin` o sul rail degli attuatori `Vmot`, dietro i fusibili esterni.
- **Le protezioni dei carichi sono nel firmware.** Sovracorrente, stallo, interblocchi e sequenze sono affidati al firmware, che legge la corrente su ogni carico. Nessun limitatore hardware: è una scelta del 2026-10-22, nata sul pistone ed estesa a pompa e valvola.
- **Stato sicuro per sola rete passiva** (REQ-SW-002). Con l'MCU in reset tutto è fermo. Vale anche per le uscite sull'expander, con un'eccezione dichiarata (§5.2).

## 1. Requisiti

### 1.1 Elettrici

**REQ-EL-003** (Must, Open) — Pilotaggio della **valvola motorizzata di scarico delle acque chiare** (12 V), con **misura di corrente** (Confirmed, utente 2026-10-14).

*La valvola.* L'utente ha indicato una U.S. Solid 1/2" a sfera in ottone, 9–24 V AC/DC, a 3 fili (Amazon B07CWMRZXK, fonte debole). Il costruttore non dichiara la corrente a 12 V ("max 2 W"; un rivenditore parla di ≤ 500 mA senza dire a quale tensione). Il titolo Amazon ("3 fili + ritorno automatico + NC") contraddice il catalogo U.S. Solid: lì il 3 fili mantiene la posizione, mentre il ritorno automatico è del 2 fili con condensatore. Identità e cablaggio vanno verificati sull'unità reale (OPEN-04).

*Cablaggio e topologia.* Secondo lo schema della scheda prodotto fornito dall'utente (fonte debole, da verificare con il multimetro):
- nero = massa;
- rosso a + = apre;
- blu a + = chiude, un filo alla volta.

Da qui la scelta di **due interruttori high-side**, con il nero a massa attraverso lo shunt. La valvola a 3 fili mantiene la posizione senza alimentazione, quindi non c'è una chiusura di sicurezza se manca corrente.

*Caso di progetto* (Assumed, da sostituire con la misura): 0,5 A in marcia e 2 A di picco o stallo a 10–14,6 V, retti per tutto il tempo di manovra (≤ 10 s).

*Rev. 1:* foglio [`a2`](schematic/a2_valvola.md):
- due P-MOSFET Q6/Q8 con piloti BSS138;
- shunt 3 × 5 mΩ con INA180A2 verso l'ADS1115 AIN1.

L'interblocco rosso/blu è **solo nel firmware** (§5.1).

*Acceptance:* misura di corrente con risoluzione ≤ 20 mA e fondo scala ≥ 2,5 A.

**REQ-EL-004** (Must, Open) — Pilotaggio **bidirezionale del pistone** (attuatore lineare 12 V) di scarico delle grigie, con **misura di corrente** (Confirmed, utente 2026-10-14).

*L'attuatore.* L'utente acquisterà un attuatore **con finecorsa interni** (Confirmed, 2026-10-14, S-LIN-01). Il VEVOR 12 V da 152 mm e 1000 N (Amazon, fonte debole) è solo un candidato: l'unico dato è "5 A" di assorbimento, senza dire se nominale o di stallo, con duty del 25 %.

L'utente ha misurato il 2026-10-28, a 12 V e dal display di un alimentatore da banco (valori medi):
- 0,6 A a vuoto;
- 1,5 A con un carico molto superiore a quello d'uso.

Spunto e stallo non sono misurabili dall'utente: si registreranno in situ con la catena di misura della scheda.

*Caso di progetto* (Assumed): 5 A in marcia e 10 A di stallo. **Soglia di lavoro massima: 7 A** (Confirmed, utente 2026-10-15, S-LIN-05). Il firmware spegne l'enable entro 200 ms se la corrente supera 7 A dopo il blanking dello spunto. Così il relè di inversione (limite continuo 8 A) e la catena di potenza non portano mai più di 7 A in regime, e lo stallo diventa un guasto da interrompere, non un funzionamento.

*Perché relè più MOSFET e non un ponte H.* Il senso di marcia cambia di rado e solo a motore fermo. Un relè DPDT per l'inversione più un solo MOSFET low-side per l'accensione costano meno di un ponte a quattro MOSFET con il suo pilota, e non hanno il rischio di conduzione incrociata. La topologia iniziale, con due relè a bobine separate e frenata dinamica, è stata semplificata nello schematico.

*Rev. 1 (foglio 2, S-LIN-02…08, Assumed):*
- **Inversione:** relè **K3 TE RTE24012** (DPDT, bobina unica 12 V da 360 Ω su `Vmot`, ricircolo D8 1N4148WS). COM1 va a P5.1 e COM2 a P5.2; NO1 e NC2 sono su `Vmot`; NC1 e NO2 sono sul ritorno commutato `GND_SW`.
  - Bobina eccitata: si chiudono i contatti NO e il motore va "avanti".
  - Bobina diseccitata: si chiudono i contatti NC e il motore va "indietro".
  - Non c'è frenata dinamica.
- **Accensione (S-LIN-03):** `GND_SW` passa da **Q5 NCE6050KA** e poi dallo shunt R36 verso massa.
  - **Gate:** `OUT_LINEAR_MOTOR_ENA` (GP3) accende, attraverso R30 1 kΩ, il LED del TLP293 **U6**. Il collettore di U6 è su `Vmot` e l'emettitore pilota il gate di Q5 attraverso R31 1 kΩ. R32 47 kΩ scarica il gate; lo Zener D10 da 12 V limita V_GS.
  - **Ricircolo:** lo Schottky **D9 SS56**, da `GND_SW` a `Vmot`, richiude la corrente del motore allo spegnimento.
- **Direzione:** `OUT_LINEAR_MOTOR_DIR` (GP2) pilota attraverso R28 1 kΩ il BSS138 **Q4**, con pull-down R29 47 kΩ, che eccita la bobina di K3.
- **Indicazione:** i LED4/LED5 in antiparallelo sull'uscita, con R27 4,7 kΩ, indicano il senso.
- **Connettori (S-LIN-08):** P4 è l'ingresso del rail degli attuatori, P5 il motore.
- **Misura (S-LIN-04):** shunt R36 5 mΩ, poi INA180A2 **U7** (G = 50) con filtro R33/R34 10 Ω e 100 nF, poi R35 1 kΩ, C8 100 nF e lo Zener D11 da 3,3 V, fino all'**ADS1115 AIN0**. La sensibilità è ≈ 0,248 V/A: 7 A danno 1,74 V e 10 A 2,48 V. 12 A danno 2,98 V, al ginocchio di D11: la linearità è certa fino a ≈ 10–11 A (§5.1). Il LSB vale ≈ 0,5 mA e l'offset ≈ ±30 mA.
- **Sequenza obbligatoria, solo firmware (S-LIN-06):**
  1. enable spento;
  2. attesa ≥ 20 ms;
  3. commutazione di K3;
  4. attesa ≥ 20 ms;
  5. enable acceso.

  Così i contatti di K3 non aprono né chiudono mai sotto carico; non c'è un interblocco hardware sul gate. Il timeout di manovra è ≈ 11 s per 152 mm, e la fine corsa si riconosce dal calo di corrente.
- **Stato sicuro (S-LIN-07):** con GP2/GP3 flottanti o in reset U6 e Q4 sono spenti. Il motore resta senza corrente e K3 diseccitato, cioè in posizione "indietro", che senza corrente è irrilevante.

Il punto debole sono i **contatti di K3**: il datasheet TE dà il rating DC induttivo solo a 24 VDC / 2 A, quindi la tenuta a 7 A non è dimostrata e poggia sulla sequenza del firmware (issue #10). Anche Q5 ha poco rame sul drain (issue #12).

*Se gli I/O passano per l'expander:* lo spegnimento resta nel firmware, senza un percorso indipendente dal bus. Il doppio guasto "bus bloccato + finecorsa difettoso" è accettato (Confirmed, utente 2026-10-22).

*Acceptance:* misura di corrente con fondo scala ≥ 12 A e risoluzione ≤ 100 mA; stallo e fine corsa riconosciuti dalla corrente. In più, [B] su 3 esemplari di K3:
- caduta di tensione ai capi di NO e NC a 5 A e a 7 A;
- temperatura del corpo dopo una corsa;
- 1000 cicli avanti/indietro;
- pull-in di K3 a −10 °C con la `Vmot` minima (operate max 8,4 V).

**REQ-EL-005** (Must, Confirmed/Open) — **4 uscite a relè generiche, contatto N.O.** (Confirmed, utente 2026-10-14). Portata dei contatti e carichi per canale sono da definire (OPEN-13); se ≤ 2 A, si riusa lo stadio relè della rev. 1 (IM06 + BSS138) replicato quattro volte. Il 2026-10-26 l'utente ha spostato queste uscite sulla **scheda elettrica**; l'assegnazione formale del REQ (e di OPEN-13) all'`board-thunder/frd.md` resta da fare. Sull'idraulica restano due relè dedicati: la telecamera (EL-012) e l'uscita "Enable Switch" (EL-016).

**REQ-EL-010** (Must, Assumed) — Pilotaggio on/off della **pompa dell'acqua 12 V DC** (utente, 2026-10-26). Tipo, corrente e comando non sono misurati (NEW-1).

*Come è fatto e perché:* interruttore **low-side** a N-MOSFET sul ritorno della pompa, gate pilotato da un fotoaccoppiatore, Schottky di ricircolo. È la stessa famiglia di circuito del pistone, già dimensionata. È on/off perché il PWM non è stato richiesto: lo spegnimento lento (τ ≈ 125 µs, 300–400 µs in tutto) non lo permetterebbe.

*Caso di progetto* (Assumed): ≤ 5 A in marcia e ≤ 8 A di picco o stallo, a 10–14,6 V con picchi di rail fino a ≈ 38 V (REQ-EL-002). Oltre gli 8 A vanno rivisti shunt, MOSFET e connettori.

*Stato sicuro:* con il GPIO in reset o flottante la pompa è spenta per sola rete passiva.

*Rev. 1:* foglio [`a9`](schematic/a9_pompa.md): Q2 NCE6050KA, TLP293 U2, comando da GP14. Il collettore di U2 è su `Vin` (§5.1); il rame del drain è insufficiente sopra ≈ 5 A (issue #12).

*Acceptance:*
- [B] pompa spenta con il GPIO flottante, in reset e a MCU spenta;
- [B] V_GS ≥ 9 V con il rail a 10 V e ≤ 13 V con il rail a 16 V;
- [B] T_J stimata dalla ΔT del case < 125 °C a 60 °C ambiente, alla corrente di regime misurata;
- [B] spegnimento senza V_DS oltre 40 V con il carico induttivo reale.

**REQ-EL-011** (Must, Assumed) — **Misura della corrente della pompa** su shunt low-side con amplificatore, verso l'ADC.

Serve a due cose (Assumed):
- lo spegnimento per sovracorrente o stallo;
- la **protezione a secco**: una pompa che gira senz'acqua assorbe meno, e il firmware la spegne.

Le soglie si fissano dopo la misura della pompa. Non c'è un limite di corrente hardware; il fusibile è esterno, a monte, dimensionato sulla pompa (stessa logica del pistone, 2026-10-22).

*Rev. 1:* R20 5 mΩ, INA180A2 U3 (G = 50), filtro 2 × 10 Ω + 100 nF, clamp 3,3 V, **ADS1115 U16 AIN2** (0x49, FSR ±4,096 V). La sensibilità è ≈ 0,248 V/A, con fondo scala di progetto ≈ 9,8 A a ≈ 2,43 V. L'ADC risolve 0,5 mA; il limite reale è l'offset dell'INA180, ≈ 30 mA. Il riferimento dell'INA180 non è Kelvin (issue #5).

*Acceptance:*
- [B] errore ≤ ±0,1 A su 0–8 A dopo calibrazione, contro un amperometro di riferimento;
- [B] calo di corrente a secco distinguibile dal regime con la pompa reale;
- [B] uscita ≤ 3,3 V con la pompa in stallo.

**REQ-EL-012** (Must, Assumed) — **Uscita a relè per l'alimentazione della telecamera dello scarico delle grigie** (utente, 2026-10-26): contatto N.O., con l'alimentazione presa dal rail dell'attuatore. Corrente della telecamera e punto di presa non sono noti (OPEN-16).

*Rev. 1 (S-AUX-01, S-AUX-03, S-AUX-04):*
- **Relè:** **K2 Omron G6K-2F-Y DC5** (LCSC C47190), contatti da 1 A a 30 VDC, bobina 5 V sul `+5V`.
- **Contatto:** COM su **`Vmot`**, uscita su **CN3** (pin 1 = contatto, pin 2 = GND). La telecamera è quindi accesa solo con il rail degli attuatori presente e non è protetta dalla scheda (EL-014).
- **Pilota:** BSS138 Q3 con R18 1 kΩ e pull-down **R21 4,7 kΩ**; ricircolo D4 verso `+5V`; LED3 con R12 1,5 kΩ (≈ 2 mA).
- **Comando:** `CAM_PWR_CMD` dal PCA9536 **IO1**.

I contatti bastano se la telecamera assorbe ≲ 0,5 A compreso lo spunto. Il requisito ammetteva fino a 2 A (§5.1).

*Stato sicuro:* relè diseccitato a MCU spenta e all'accensione dell'expander (S-AUX-05, §5.2).

*Acceptance:*
- [B] telecamera spenta con il GPIO flottante, in reset e a MCU spenta;
- [B] contatto con il carico reale entro i limiti del relè;
- [B] pull-in con `+5V` ≈ 4,7 V.

**REQ-EL-013** (Must, Assumed) — **Due ingressi digitali opto-isolati** (utente, 2026-10-26): (a) presenza di tensione sul rail degli attuatori; (b) switch di enabling. Il requisito chiedeva lo stesso circuito degli IN-AUX (EL-009) e i requisiti di EL-008. Tensione e tipo dello switch non sono noti (OPEN-16).

*Perché servono:*
- **Rail degli attuatori:** il firmware **non attua** pistone e valvola se il rail manca (S-AUX-08). Per il 12 V principale non serve una lettura, perché senza `Vin` la logica è spenta.
- **Switch di enabling:** l'utente ha deciso (S-AUX-08, R4) che **abilita la pompa** nel firmware. È un'abilitazione software, senza effetto sull'hardware.

*Rev. 1:*
- **(a) `SIG_ACT_RAIL` (S-AUX-07):** `Vmot` passa per R26 2,2 kΩ e accende il LED del TLP293 U5, con un 1N4148WS (D18) in antiparallelo. L'uscita ha il pull-up R25 12 kΩ, è attiva bassa quando il rail è presente, e va al PCA9536 **IO2**. La soglia stimata è ≈ 3 V; il rail spento deve scendere sotto ≈ 1 V.
- **(b) `SIG_ENA_SW` (S-AUX-06):** lo switch è collegato fra `+12V` (CN2.2) e CN2.1, poi R5 2,2 kΩ e il LED di U1, con D19 in antiparallelo. L'uscita ha il pull-up R1 12 kΩ, è attiva bassa e va **direttamente su GP15** (motivo in `a8` §3), con TP9 sul segnale.

Le soglie non sono quelle di EL-008: lo scostamento è accettato perché i segnali restano interni all'impianto (§5.1). Il cavo dello switch porta fuori dalla scheda il `+12V` della logica: un corto sul cavo fa scattare il PTC e spegne tutta la logica (§5.3).

*Acceptance:*
- [B] stato corretto con il rail presente/assente e lo switch aperto/chiuso;
- [B] nessun falso stato durante le manovre di motore e valvola (rumore sul rail).

**REQ-EL-014** (Must, Assumed; *perimetro Confirmed, utente 2026-10-30*) — **Protezione dell'alimentazione principale: solo la logica, nessuna protezione sugli attuatori (`Vmot` compresa).**

Proteggere anche pompa e motori avrebbe richiesto componenti da decine di ampere. L'utente ha deciso di proteggere la **logica**: buck 12 → 5 V, bobine e LED dei relè, ingresso dello switch di enabling, reti di gate. I carichi si proteggono **dal firmware**: niente attuazione senza tensione letta (`SIG_ACT_RAIL` per `Vmot`; per il 12 V principale basta che la logica sia accesa, `a10` §1).

*Requisiti derivati (Assumed):*
- **(a)** La rete 12 V si divide in `Vin` (grezza, carichi) e `+12V` (logica, a valle di PTC, Schottky e TVS).
- **(b)** La logica sopravvive a −16 V e a 16 V continui sull'ingresso, con V_C < 36 V ai capi del TPS560430X (36 V operativi, 38 V assoluti) contando l'impedenza serie.
- **(c)** **`Vmot` non ha alcuna protezione sulla scheda** (utente, 2026-10-30): bobina di K3 con D8, collettore di U6, reti di gate della valvola e contatto di K2 restano non protetti.
- **(d)** Sovratensione e inversione su `Vmot` ricadono su carichi, K3, U6 e sul fusibile a monte (accettato).

*Rev. 1:* catena U18 PTC → D20 SS14 → TVS, in [`a10`](schematic/a10_budget_alimentazione.md) §2. Il pilota di gate della pompa (collettore di U2) è su `Vin` e non sulla logica protetta (§5.1).

*Acceptance:*
- [B] −16 V per 5 min sull'ingresso: la logica non assorbe corrente e poi riparte;
- [B] V_C misurata sul pin VIN del buck con l'impulso di prova ≤ 36 V;
- [B] con 16 V continui il TVS non conduce (I_R ≤ 1 µA a 18 V dichiarati);
- [B] con 12 V in ingresso la logica non scende sotto ≈ 11 V a 0,35 A.

**REQ-EL-015** (Must, Assumed; *scenario e criterio di successo Confirmed, utente 2026-11-04*) — **Sopravvivenza allo sgancio del BMS sotto carico.**

*Lo scenario (utente).* Il BMS della batteria LFP si apre per **sovracorrente > 200 A** (inverter da 2000 W più i carichi 12 V della cellula), mentre sul bus restano **MPPT, DC-DC e inverter**.

*Che cosa si chiede.* La scheda *shall* **sopravvivere senza danni permanenti**; non deve funzionare durante l'interruzione. Quando il bus torna a 12–14,6 V *shall* **ripartire da sola**, senza sostituire componenti o fusibili; il PTC può scattare e riarmarsi.

*Requisiti derivati (Assumed):*
- **(a) Impulso di apertura:** fino a ≈ 38 V per qualche ms, coperto dal clamp di EL-002/EL-014.
- **(b) Sovratensione sostenuta** con la batteria scollegata e le sorgenti attive: livello e durata dipendono dalla tensione a vuoto e dall'OVP di MPPT e DC-DC (OPEN-18). Per la rev. 1 è **garantita fino a 24 V**, il V_max del PTC, e solo per la logica (Confirmed, §5.1).
- **(c) Bus a zero dopo lo sgancio:** stato sicuro per sola rete passiva (REQ-SW-002).
- **(d) Perimetro:** carichi e `Vmot` restano non protetti, come in EL-014, finché l'utente non dice se "la scheda sopravvive" li comprende (OPEN-18).

*Acceptance:*
- [B] impulso di prova a 38 V per qualche ms sul bus, con sorgente a bassa impedenza: logica integra, nessun componente anomalo caldo;
- [B] sovratensione sostenuta al livello e per la durata congelati: PTC e TVS integri, ripartenza al ritorno a 12–14,6 V;
- [B] bus a 0 V per ≥ 5 s con la pompa attiva: alla ripartenza pompa e valvola spente, nessuno stato non comandato.

Calcoli: `a10` §2.

**REQ-EL-016** (Should, Assumed; *carichi Confirmed, utente 2026-11-18*) — **Uscita "Enable Switch"**: un contatto N.O. che comanda **LED** ed eventualmente un **relè di potenza esterno**, **limitato a I_max ≤ 1 A** (decisione utente del 2026-11-18). La richiesta iniziale era < 2 A; il limite di 1 A segue la portata dei contatti del relè montato. La corrente della bobina del relè esterno va contata nel carico, e il suo diodo di ricircolo sta sul relè esterno, non sulla scheda.

*Rev. 1 (S-AUX-02):*
- **Relè:** **K1**, uguale a K2 (G6K-2F-Y, bobina 5 V sul `+5V`).
- **Contatto:** COM su **`Vin`**, uscita su **CN1** (pin 1 = contatto, pin 2 = GND).
- **Pilota:** Q1 BSS138 con R9 1 kΩ e pull-down **R10 4,7 kΩ**; ricircolo D2; LED1 ("AUX") con R4 1,5 kΩ.
- **Comando:** dal PCA9536 **IO0**. Sul foglio la rete si chiama ancora `AUX_CMD` / `OUT_AUX`: il nome va allineato (§5.4, R1).

*Stato sicuro:* relè diseccitato a MCU o alimentazione spente, per sola rete passiva. Dopo un reset della sola MCU resta nell'ultimo stato (§5.2).

*Acceptance:*
- [B] uscita spenta con il GPIO flottante, in reset e a MCU spenta;
- [B] corrente commutata ≤ 1 A con il carico reale;
- [B] pull-in con `+5V` ≈ 4,7 V.

**Ingresso IN-AUX2** (REQ-EL-009 e REQ-EL-008, definiti in [`../board-thunder/frd.md`](../board-thunder/frd.md)): previsto sull'idraulica come copia di IN-AUX1, **non realizzato nella rev. 1**. Il segnale è diventato l'uscita "Enable Switch" (EL-016).

### 1.2 Interfaccia / protocollo

**REQ-IF-001** (Must, Confirmed) — **IMU (accelerometro) e magnetometro su I²C**, con driver **ESPHome nativo** (vincolo Confirmed, 2026-10-22). Precisione richiesta (Confirmed, utente 2026-10-22): **assetto (roll/pitch) ≤ 1°, heading del camper ≤ 5°**.

L'assetto serve al livellamento con i cunei; l'heading dice l'orientamento del camper. In un veicolo con scocca d'acciaio, batteria e carichi induttivi, ±5° di heading richiedono:
- calibrazione hard-iron/soft-iron a camper montato;
- compensazione dell'inclinazione con l'accelerometro;
- un magnetometro lontano da relè, motori e cavi di corrente.

Il componente ESPHome dà solo il campo grezzo: calibrazione e compensazione sono nel firmware. MPU-6050 e HMC5883L sono stati esclusi per il ciclo di vita (NRND e dismesso nel 2016; fonti deboli).

*Posizione* (Confirmed, utente 2026-10-22 e 2026-10-26): sulla scheda idraulica, con il magnetometro in un angolo lontano da relè, motori e cavi di corrente. *Componenti* (congelati, utente 2026-10-22): ST **LSM6DSOX** (U13) e MEMSIC **MMC5983MA** (U11). Realizzazione e distanze: [`a7`](schematic/a7_imu_magnetometro.md) (S-IMU-01…03).

*Acceptance:*
- [B] roll e pitch entro ±1° rispetto a una livella digitale, a camper fermo;
- [B] heading entro ±5° rispetto a una bussola di riferimento dopo la calibrazione, con i carichi spenti e accesi.

**REQ-IF-002** (Must, Confirmed) — **Ricevitore GPS su UART**, unità **esterna** su un connettore a 4 poli passo 2,5 mm: due poli di alimentazione più TX/RX (Confirmed, utente 2026-10-22). Sta sulla scheda idraulica (Confirmed, 2026-10-26).

*Rev. 1 (S-GPS-01):*
- **Connettore:** U9 JST B4B-XH-A.
  - Pin 1 = +5 V; pin 4 = GND.
  - Pin 2 = RX del modulo, da GP16 (TX del C6).
  - Pin 3 = TX del modulo, verso GP17 (RX del C6).
- **Modulo:** GY-NEO6MV2 (NEO-6M), indicato ma non verificato: tensione e livelli a 3,3 V vanno confermati sul pezzo; baud e protocollo sono da definire.
- **PCB:** il footprint di U9 è sbagliato (§5.1, issue #11).

*Acceptance:* [B] fix con il modulo reale alimentato dal `+5V`.

**REQ-IF-003** (Must, Confirmed) — **Livello del serbatoio delle acque chiare** da un sender resistivo a galleggiante di tipo automotive, **0–190 Ω** verso massa (scelta dell'utente). Il verso della caratteristica (0 Ω = vuoto o pieno) va verificato sul pezzo (OPEN-15). Connettore richiesto: JST XH (Confirmed, utente 2026-10-15).

*Rev. 1:* foglio [`a4`](schematic/a4_serbatoio_chiare.md) (S-CLN-01…03, S-CLN-05). Invece di stabilizzare l'eccitazione, che arriva da un GPIO ed è incerta di ±0,3 V, la si misura: un **INA219** legge corrente e tensione sul sender e il rapporto dà la resistenza (scelta dell'utente del 2026-10-17). L'errore atteso, dai limiti del datasheet TI Rev. G, è 1,5 % del fondo scala (p95) senza taratura.

Due scostamenti, entrambi accettati:
- **Nessuna rete di clamp sul nodo del livello** (Confirmed, utente 2026-10-17). La tenuta a 24 V poggia sul rating di 26 V dell'INA219.
- **Connettore:** CN4 è un morsetto a vite invece di un JST XH (§5.1).

*Acceptance:* lettura monotona su tutta la corsa; errore ≤ ±5 % del fondo scala dopo la taratura a tre punti (vuoto, metà, pieno); la soglia è Assumed.

**REQ-IF-004** (Must, Confirmed) — **Temperatura del serbatoio delle acque chiare** con un **Maxim/ADI DS18B20 1-Wire** (Confirmed, utente 2026-10-15), cablato a tre fili (VDD, DQ, GND; Assumed: il modo parassita è escluso). Lo scopo e il range sono ancora da definire (OPEN-05).

**VDD è collegato direttamente al 3V3, senza protezione** (rischio accettato, Confirmed, utente 2026-10-15): un guasto oltre 3,6 V sul filo VDD retroalimenta il 3V3.

*Rev. 1 (S-CLN-04):*
- DQ va su GP20 con il pull-up R53 da 4,7 kΩ, senza resistore serie né clamp (§5.1);
- connettore U10 JST B3B-XH-A: 1 = GND, 2 = DQ, 3 = VDD.

*Acceptance:*
- [B] sensore rilevato dal firmware, temperatura ambiente entro ±1 °C di un riferimento;
- [B] 24 V continui per 5 min su DQ senza danno (non applicabile nella rev. 1, §5.1);
- [B] lettura stabile con il cavo reale.

**REQ-IF-009** (Must, Open) — Interfaccia verso un **comando remoto in cabina** per lo scarico dei serbatoi; lato remoto ESP8266/RP2040. Proposta in OPEN-07 (§4). **Fuori perimetro nella rev. 1.**

**REQ-IF-011** (Must, Open) — **Ingresso per la sonda di pieno del serbatoio delle grigie**, oggi collegata al morsetto 13 ("WASTE WATER TANK", 2 poli) del CBE DS300. Serve a vedere in Home Assistant il serbatoio pieno.

Il manuale CBE PC100/PC200/DS300 descrive la sonda solo come "tank probe with screws SS/P", senza tensione, polarità, soglia o corrente ([manuale](https://camperforum.nl/handleidingen/cbe/CBE_PC100_PC200_DS300_EN.pdf), copia di terzi). I forum ([camperonline](https://www.camperonline.it/forum/tecnica/cellula-abitativa/sensore-acque-grigie-dubbio-collegamento/233577), fonte debole) parlano di due fili con faston e di rilevazione per continuità attraverso l'acqua. Si assume quindi una **sonda conduttiva a due elettrodi** (Assumed). Se la sonda verrà spostata sulla scheda o resterà anche sul DS300 è da decidere (OPEN-14).

*Rev. 1:* foglio [`a3`](schematic/a3_sonda_grigie.md) (S-GRY-01…05):
- partitore eccitato a impulsi da GP4, ≈ 50 ms ogni 5 s;
- lettura sull'ADS1115 AIN3 con PGA ±4,096 V;
- protezione di campo con R3 e la clamp D1, e R8 da 2,2 kΩ sul ritorno;
- stato sicuro per pull-down.

La soglia proposta per "pieno" è R_w ≈ 23,5 kΩ (2,0 V), non misurata.

*Acceptance:*
- [B] "pieno" con la sonda immersa nell'acqua del serbatoio e "vuoto" con la sonda asciutta;
- [B] 24 V e −16 V continui sull'ingresso per 5 min senza danno;
- [B] corrente di eccitazione ≤ 0,2 mA.

Le soglie si confermano dopo OPEN-14.

**REQ-IF-013** (Could, Assumed) — **Interfaccia CAN** (richiesta utente del 2026-10-28).

*Le risposte dell'utente (2026-10-28, Confirmed, S-CAN-01):*
- **bus privato** fra nodi dell'utente, senza collegamento al CAN del veicolo né a reti di terzi;
- il nodo trasmette e riceve;
- **250–500 kbit/s** su cavo **fino a 10–20 m**;
- **massa comune, senza isolamento**.

*Requisiti derivati (Assumed):*
- **Per la lunghezza e la velocità:** un transceiver automotive con buona immunità EMC, e CAN classico, perché il TWAI del C6 non fa CAN-FD.
- **Livelli e alimentazione:** livelli logici a 3,3 V verso il C6.
- **Protezione:** contro guasti verso il +12 V del camper (≥ ±24 V auspicabile) e contro l'ESD.
- **Timeout di dominante:** un TXD bloccato basso non deve bloccare il bus.
- **Configurazione:** modo silenzioso o standby impostato con una resistenza; terminazione 120 Ω selezionabile a saldatura, perché la scheda può essere nodo intermedio o terminale.

*Rev. 1:*
- **Transceiver (S-CAN-02):** **TI TCAN1042HVDRQ1** (U14, scelto dall'utente il 2026-10-28, dati mono-fonte in `components.md`), con VCC sul `+5V` e VIO sul 3V3. STB è a massa, quindi è sempre in modo normale. TXD viene da **GP21**, che al reset ha il pull-up e tiene il bus recessivo; RXD va su **GP22**. Il timeout di dominante è di 1,2–3,8 ms; la tenuta ai guasti sul bus è di ±70 V e l'ESD di ±16 kV.
- **Terminazione (S-CAN-03):** **R56** da 120 Ω fra CANH e CANL, a saldatura (§5.1).
- **Connettore (S-CAN-04):** **CN6** KF2EDGR 2,54 mm a 3 poli: 1 = CANL, 2 = CANH, 3 = GND. Non ci sono TVS né choke sul connettore.
- **Firmware:** ESPHome `esp32_can` supporta il C6.

*Aperti:* il protocollo applicativo, il numero di nodi e la topologia.

*Acceptance:*
- [B] frame scambiati con un secondo nodo a 250 e 500 kbit/s su 20 m di cavo reale, senza errori di bus per 10 min;
- [B] bus recessivo durante reset e boot;
- [B] 24 V continui su CANH/CANL per 5 min senza danno (soglia Assumed);
- [B] con TXD forzato basso il transceiver rilascia il bus entro il timeout di dominante.

## 2. Punti aperti

| ID | Domanda | Requisiti |
|---|---|---|
| OPEN-04 | **Da misurare sulle unità reali a 10 V e 12 V:** corrente a vuoto, sotto carico e in stallo, e comportamento ai finecorsa di valvola e pistone; cablaggio della valvola (schema utente: nero −, rosso apre, blu chiude, da verificare col multimetro; il motore si ferma a fine corsa?); modello definitivo del pistone, con finecorsa interni (Confirmed 2026-10-14; il VEVOR è solo un candidato). **Misura utente del 2026-10-28 (pistone):** 0,6 A a vuoto, 1,5 A con un carico molto superiore all'uso, targa 5 A max, a 12 V dal display dell'alimentatore (valore medio). Spunto, stallo e prova a 10 V non sono misurabili dall'utente: si registreranno in situ con la catena shunt + INA180 e un log del picco nel firmware. Fino ad allora valgono il caso di progetto e la soglia di 7 A | EL-003, EL-004 |
| OPEN-05 | Temperatura del serbatoio: tipo chiuso il 2026-10-15 (DS18B20). Resta: scopo (solo monitoraggio, avviso antigelo, azione automatica?) e lunghezza del cavo (~~VDD protetto da 24 V~~: deciso, nessuna protezione) | IF-004 |
| OPEN-07 | Interfaccia del comando in cabina, vedi §4. La premessa è superata dal 2026-10-26: l'RS485 è sull'elettrica e le schede non sono collegate fra loro; il comando potrebbe essere un nodo Zigbee (ESP32-C6/H2 con ESPHome) sulla stessa rete, o Wi-Fi | IF-009 |
| OPEN-13 | 4 relè generici: carichi previsti per canale, corrente e tensione dei contatti, solo 12 V DC o anche 230 V AC, assorbimento delle bobine | EL-005 |
| OPEN-14 | Sonda delle grigie (morsetto 13 del DS300): da misurare con il multimetro sul DS300 reale la tensione a vuoto fra i due poli (DC o AC, polarità), la corrente di corto e la resistenza della sonda in aria, immersa e sporca; sonda spostata sulla scheda o in parallelo al DS300? | IF-011 |
| OPEN-15 | Sender del livello delle chiare, da misurare sul pezzo reale: resistenza a vuoto e a pieno (0 Ω = vuoto o pieno?), due fili o corpo a massa, corrente massima tollerata, lunghezza del cavo | IF-003 |
| OPEN-16 | Telecamera dello scarico e ingressi degli attuatori: corrente della telecamera; punto di presa dell'alimentazione sull'attuatore (a monte o a valle del suo pilota); tensione e tipo dello switch di enabling. Deciso: lo switch abilita la pompa nel firmware, e il firmware non attua pistone e valvola a rail assente | EL-012, EL-013 |
| NEW-1 | **Pompa:** requisiti scritti il 2026-10-26 (EL-010, EL-011, Assumed). Resta da **misurare sulla pompa reale** a 10 V e 12 V: modello e tipo (12 V DC a membrana?), corrente a vuoto, a regime, di spunto, di stallo e a secco, presenza di un pressostato interno (cambia la corrente a pompa ferma), connettore e fusibile | EL-010, EL-011 |
| OPEN-18 | **Sgancio del BMS (EL-015):** (1) tensione a vuoto e soglia di sovratensione (OVP) di MPPT e DC-DC con la batteria scollegata, e loro tempo di reazione; (2) il BMS apre solo il lato scarica o tutto il bus? (3) "la scheda sopravvive" comprende anche carichi e `Vmot`, oggi non protetti per scelta (EL-014), o solo la logica? | EL-015, EL-014, EL-002 |

## 3. Registro delle assunzioni

- **Correnti di valvola e pistone.** Valvola 0,5 A in marcia e 2 A di picco; pistone 5 A in marcia e 10 A di stallo. Sono ipotesi di caso peggiore, non da datasheet (OPEN-04). Il rapporto fra i due fondo scala ha portato a **due canali di misura separati**, da 2,5 A e da 12 A (Confirmed, utente 2026-10-14).
- **Misura sul pistone (2026-10-28).** I valori misurati sono più bassi del caso di progetto, che resta Assumed finché l'utente non decide di abbassarlo, perché spunto e stallo non sono misurati.
- **Pompa.** ≤ 5 A in marcia, ≤ 8 A di stallo, on/off, fondo scala 9,8 A: sono ipotesi di progetto, perché nessuna pompa è stata ancora identificata (NEW-1).

## 4. Proposta per OPEN-07: comando in cabina

La proposta originale confrontava quattro soluzioni per il comando in cabina:

| Opzione | Cavo | Esito |
|---|---|---|
| A. Slave Modbus sull'RS485 dell'SDM120 | 4 fili | Raccomandata allora |
| B. RS485 dedicato | 4 fili | Secondo transceiver e UART |
| C. Solo Wi-Fi verso Home Assistant | 2 fili | Il comando dipende da Wi-Fi e HA |
| D. Pulsanti e LED a 12 V | ≈ 6 fili | Più I/O sulla scheda |

La raccomandazione era la **A**, coerente con REQ-IF-010. Dal 2026-10-26 però l'RS485 sta sulla scheda elettrica e le due schede non sono collegate. Oggi l'alternativa più naturale è un nodo Zigbee in cabina sulla stessa rete. La decisione è aperta e la rev. 1 non prevede nulla (IF-009 fuori perimetro).

## 5. Scheda realizzata (rev. 1)

### 5.1 Scostamenti dai requisiti

Per ogni scostamento fra i requisiti e lo schematico realizzato, la tabella riporta la decisione presa o da prendere.

| REQ | Scostamento | Decisione |
|---|---|---|
| IF-002 | Il requisito chiede un connettore a 4 poli passo 2,5 mm (JST XH); il footprint di U9 è quello del modulo NEO-6M (4 pin passo 2,54 mm, foro 0,91 mm, 4 fori Ø 3,1 mm per il fissaggio del modulo). | Open (issue #11) |
| IF-003 | Connettore **JST XH** richiesto; il sender è su **CN4**, morsetto a vite KF2EDGR a 2 poli, passo 2,54 mm. | Accettato (C) |
| IF-004 | 24 V su DQ senza danno: il DQ non ha protezione (nessun resistore serie né clamp); un guasto oltre 3,6 V arriva al GPIO e al 3V3. | Rischio accettato (C); acceptance 24 V su DQ non applicabile |
| IF-013 | Terminazione R56 a saldatura (non a jumper); nessun modo silenzioso (STB a GND); CN6 a 3 poli (CANL, CANH, GND). | Accettato (C) |
| IF-013 | La terminazione doveva essere **non popolata di default**; R56 è nella distinta e nel pick&place, quindi è montata in produzione. Va dissaldata se la scheda non è un nodo terminale. | Open (rilevato il 2026-12-10) |
| EL-003 | Il requisito ipotizzava un interblocco hardware fra rosso e blu; l'interblocco è solo nel firmware. Accenderli insieme alimenta i due fili di comando della valvola, senza cortocircuito. | Assumed (specifica congelata): da confermare |
| EL-005 / EL-012 | "≤ 2 A, stadio IM06": realizzato con relè Omron G6K-2F-Y da **1 A a 30 VDC**, bobina 5 V sul `+5V`. | Accettato; verifica [B] del `+5V` con K1 e K2 eccitati |
| EL-009 | **IN-AUX2 non realizzato** sulla scheda idraulica (il segnale è diventato l'uscita "Enable Switch", EL-016). | Accettato |
| EL-013 | Soglie "≥ 8 V / ≤ 2 V" non rispettate: con R5/R26 da 2,2 kΩ l'attivazione è a ≈ 3 V; circuito semplificato, senza Zener in serie, con 1N4148WS in antiparallelo. | Accettato: segnali interni all'impianto |
| EL-004 | Fondo scala ≥ 12 A: 12 A danno 2,98 V, al ginocchio del clamp D11 3,3 V; linearità certa fino a ≈ 10 A. | Da verificare [B] |
| EL-014 | Il pilota di gate della pompa doveva stare sulla logica protetta; il collettore del TLP293 U2 è su `Vin` (rete grezza, senza PTC né TVS). Lo Zener D5 limita comunque V_GS. | Open (rilevato il 2026-12-10) |
| EL-014 / EL-015 | Sovratensione sostenuta garantita: **24 V** (V_max del PTC U18), solo logica. | Confermato (C) |
| EL-007 | Consumo a riposo non valutato (stima della logica ≈ 40–80 mA dal 12 V). | Open (OPEN-08) |
| IF-009 | Interfaccia del comando in cabina assente su questa scheda. | Fuori perimetro |

### 5.2 Stato sicuro (REQ-SW-002)

Con l'MCU in reset, i GPIO flottanti o l'alimentazione della logica assente, la scheda si porta in uno stato sicuro **per sola rete passiva**:
- pompa spenta;
- pistone senza corrente;
- valvola ferma;
- eccitazioni del livello e della sonda a riposo;
- relè K1/K2 diseccitati;
- bus CAN recessivo.

Tutte le uscite native stanno su pin senza pull al reset (`a8`).

**Eccezione dichiarata (S-AUX-05, accettata):**
- **Cosa resta coperto.** K1 e K2 sono comandati dal PCA9536. A MCU spenta e all'accensione dell'expander, i cui ingressi hanno un pull-up debole di ≈ 100 kΩ, i pull-down R10/R21 da 4,7 kΩ tengono il gate a ≈ 0,15 V e i relè restano diseccitati.
- **Cosa no.** Dopo un reset della sola MCU, o con il bus I²C bloccato, l'expander **mantiene l'ultimo stato**, perché il PCA9536 non ha un pin di reset. Il firmware scrive 0 all'avvio.

### 5.3 Rischi accettati e limiti noti

**Decisi dall'utente (Confirmed):**
- **VDD del DS18B20 diretto dal 3V3.**
- **Nessun clamp sul nodo del livello delle chiare.**
- **Carichi e `Vmot` non protetti:** nessuna resistenza da 1 Ω in serie al TVS.
- **Nessun limite di corrente hardware:** lo spegnimento è solo nel firmware.
- **Doppio guasto "bus I²C bloccato + finecorsa difettoso".**
- **Soglia del pistone a 7 A.**

Il criterio generale è che **i doppi guasti non si coprono con protezioni ridondanti**.

**Ipotesi di progetto, da verificare (Assumed):**
- **Correnti reali** di pompa, valvola e stallo del pistone, non misurate (OPEN-04, NEW-1).
- **Contatti di K3:** rating DC induttivo non dimostrato (issue #10).
- **INA180A2:** è un clone LX, con valori garantiti a 5 V; offset e guadagno vanno calibrati.
- **Sequenze e interblocchi** di valvola e pistone solo nel firmware.
- **Cavo dello switch di enabling:** porta il `+12V` della logica fuori dalla scheda, quindi un corto sul cavo fa scattare il PTC e spegne tutta la logica.
- **Pilotaggio di Q1/Q3 dall'expander:** non verificato a livello di soglia. Il gate è a ≈ 0,15 V a riposo e a ≈ 2,7 V acceso, con un carico di 9–15 mA.

### 5.4 Difetti noti e punti residui

I **difetti** trovati dopo la produzione sono registrati come issue su GitHub:

| Issue | Difetto |
|---|---|
| #5 | Riferimento degli INA180 di pompa e pistone non Kelvin: letture fantasma incrociate (rework a filo descritto nell'issue) |
| #6 | Induttore L1 del buck 5 V sottodimensionato in corrente |
| #7 | Reset dell'ESP all'avvio della pompa: filtro da prevedere sull'alimentazione |
| #8 | C22, ingresso del buck, da 25 V: sotto il clamp del TVS |
| #9 | C24/C25, uscita del buck, 6,3 V X5R: capacità effettiva probabilmente insufficiente |
| #10 | Contatti di K3 senza rating DC induttivo per 7 A |
| #11 | Footprint di U9 (GPS) sbagliato |
| #12 | Q2/Q5 senza rame di dissipazione sul drain |
| #13 | Piste di potenza da 1,27 mm al massimo, senza piani |

I **punti residui** della specifica congelata sono:

| # | Punto | Stato |
|---|---|---|
| R1 | Rinominare sul foglio la rete `AUX_CMD` / `OUT_AUX` in coerenza con EL-016. | Assumed |
| R2 | `+5V` con K1 e K2 accesi: budget al limite dei 0,6 A del buck (`a10` §6); misurare e leggere la corrente di bobina sul datasheet G6K-2F-Y DC5. | Da verificare [B] |
| R3 | Fusibile esterno su P2 (pompa) e portata dei morsetti DB2ERC 5,08 mm (P2…P5), non verificata sul datasheet. | Open |
| R4 | `SIG_ENA_SW` abilita la pompa dal firmware. | Chiuso (C) |
| R5 | Misure sul pezzo reale (§5.5), comprese le soglie del firmware. | Open |
| R6 | Il firmware di prova `firmware/h2o-test.yaml` usa ancora la vecchia mappa dell'expander: va allineato a `a8` §2. | Open (rilevato il 2026-12-10) |

### 5.5 Collaudi non ancora chiusi

Le misure sul pezzo reale ancora da fare riguardano:
- **pompa:** modello, corrente a vuoto, a regime, di spunto, di stallo e a secco, pressostato interno, fusibile e connettori;
- **valvola:** cablaggio, correnti a 10 V e 12 V, finecorsa;
- **pistone:** modello definitivo con finecorsa, stallo, comportamento ai finecorsa;
- **sender delle chiare:** resistenza a vuoto e a pieno, verso, due fili o corpo a massa;
- **sonda delle grigie sul DS300:** tensione a vuoto, corrente di corto, resistenza in aria e immersa;
- **switch di enabling:** tensione e tipo;
- **telecamera:** corrente assorbita;
- **GPS:** modello.

Da queste misure dipendono tutte le soglie del firmware.
