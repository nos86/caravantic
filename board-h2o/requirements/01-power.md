# 01 · Power

[← Requirements index](README.md) · Legend: 🟢 Confirmed · 🟡 Assumed · 🔴 Open · **[B]** bench test

**Inherited** ([`docs/frd.md`](../../docs/frd.md)):

| ID | Summary |
|---|---|
| REQ-EL-001 | LFP 12–14.6 V; survive reverse polarity and 16 V continuous |
| REQ-EL-002 | Own fuse and connector; input chain rated ≥ 40 V |
| REQ-EL-007 | Standby consumption (🔴 OPEN-08) |
| REQ-ENV-001 | −10…+60 °C, vehicle vibration, condensation |

## 1. Requirements

**Scope:** protect the **logic**, not the loads (user decision, 2026-10-30).

| ID | Requirement | Pri | Status | Acceptance |
|---|---|---|---|---|
| H2O-PWR-001 | Protection covers the logic only. Loads (pump, valve, piston, relay contacts) and the actuator rail are **not** protected by the board. | Must | 🟢 Confirmed | — |
| H2O-PWR-002 | Logic survives −16 V continuous on the input, then restarts. | Must | 🟡 Assumed | [B] 5 min, no current drawn, restart |
| H2O-PWR-003 | Logic survives +16 V continuous; the protection stays off. | Must | 🟡 Assumed | [B] clamp leakage ≤ 1 µA |
| H2O-PWR-004 | Input transient up to 38 V for a few ms: regulator input ≤ 36 V. | Must | 🟡 Assumed | [B] test pulse, measure at the regulator input |
| H2O-PWR-005 | Logic supply drop ≤ 1 V at full logic load (12 V in). | Must | 🟡 Assumed | [B] ≥ 11 V at 0.35 A |
| H2O-PWR-006 | BMS opens under load (> 200 A, MPPT/DC-DC/inverter still connected): no permanent damage. Operation during the event not required. | Must | 🟡 Assumed | [B] 38 V/ms pulse, logic intact |
| H2O-PWR-007 | Automatic restart when the bus returns to 12–14.6 V, no part replaced (a resettable fuse may trip). | Must | 🟡 Assumed | [B] |
| H2O-PWR-008 | Sustained overvoltage after BMS opening: level and duration to be fixed. Rev. 1 guarantees **24 V, logic only**. | Must | 🔴 Open | [B] at the frozen level |
| H2O-PWR-009 | Bus at 0 V for ≥ 5 s with the pump on: restart with every actuator off. | Must | 🟡 Assumed | [B] |
| H2O-PWR-010 | Logic rails stay in tolerance at the worst simultaneous load (radio TX, GPS acquisition, CAN dominant, both relays on). | Must | 🟡 Assumed | [B] +5V ≥ 4.5 V at TP7 |
| H2O-PWR-011 | USB programming with 12 V absent must not back-feed the 12 V nets. | Should | 🟡 Assumed | [B] |

## 2. Sizing (rev. 1)

### Power tree

```mermaid
flowchart LR
  BAT["LFP battery<br/>12–14.6 V"] -->|external fuse| VIN["Vin · P2"]
  VIN --> RAW["Pump · K1 contact · U2 collector"]
  VIN --> PTC["U18 PTC<br/>0.75 A"] --> D20["D20 SS14"] --> V12["+12V logic"]
  V12 --> TVS["D21 SMBJ18A"]
  V12 --> BUCK["U17 buck<br/>5.3 V"] --> D17["D17 SS14"] --> V5["+5V"]
  V5 --> LDO["U12 module LDO"] --> V33["3V3"]
  THU["board-thunder<br/>global relay + 10 A fuse"] --> VMOT["Vmot · P4"] --> ACT["Valve · piston · K2 contact"]
  classDef raw fill:#fde2e2,stroke:#c0392b
  classDef prot fill:#e2f5e9,stroke:#27ae60
  class VIN,RAW,VMOT,ACT raw
  class V12,V5,V33,BUCK,LDO prot
```

Red = unprotected (H2O-PWR-001) · green = protected logic.

### Nets

| Net | From | Feeds | Protected | Driven by |
|---|---|---|---|---|
| `Vin` | P2 (5.08 mm; 1 = +, 2 = GND), external fuse sized on the pump | pump, D3, LED2, K1 COM, U2 collector | ❌ | PWR-001 |
| `+12V` | `Vin` → PTC → SS14 | buck U17, enabling switch (CN2.2) | ✅ | PWR-002…005 |
| `Vmot` | P4, after board-thunder's 10 A fuse | Q6/Q8, K3, U6, R26 sense, K2 COM | ❌ | PWR-001 |
| `+5V` | buck → D17 | module, GPS, CAN, INA180 ×3, K1/K2 coils | ✅ | PWR-010 |
| `3V3` | module LDO (ME6217, 800 mA, weak source) | sensors, expander, ADC, pull-ups | ✅ | PWR-010 |

**No `Vin` → no logic**, so firmware needs no 12 V reading. `Vmot` is read by `SIG_ACT_RAIL` ([05](05-controller-comms-aux-io.md)).

### Protection chain

The order is fixed: PTC → diode → TVS, so the series resistance limits the TVS current.

| Part | Key data | Source | Driven by |
|---|---|---|---|
| U18 PTC Littelfuse 1812L075/24DR | I_hold 0.75 A (≈ 0.56 A at 60 °C), I_trip 1.5 A, **V_max 24 V**, R1max 0.29 Ω | PolySwitch 1812L datasheet (CERN copy) | PWR-005, 006, 008 |
| D20 SS14 | ≤ 0.5 V drop; blocks reverse polarity before the TVS | — | PWR-002 |
| D21 SMBJ18A | V_WM 18 V, V_BR 20.0–22.1 V, **V_C 29.2 V @ 20.6 A**, 600 W | Littelfuse + Vishay (V_C Littelfuse only) | PWR-003, 004 |

- **Why a Schottky, not an ideal diode:** logic ≤ 0.35 A, so 0.18 W lost; fewer parts.
- **Margin:** V_C 29.2 V vs the buck's 36 V operating limit = 6.8 V.
- **Ideal 38 V source:** ≈ 30–32 V at the buck, still < 36 V.
- **No 1 Ω in series with the TVS:** excluded by the user (2026-10-30, accepted).
- **Drop:** PTC ≤ 0.10 V + SS14 ≤ 0.5 V, so logic ≥ 11.4 V at 12 V in (PWR-005).
- **Sustained overvoltage:** 24 V, the PTC's V_max (PWR-008, 🟢 user).

### 5 V buck — TI TPS560430XDBVR (U17)

| Item | Value | Driven by |
|---|---|---|
| Rating | 600 mA, V_IN 4–36 V (38 V abs.), 1.1 MHz PFM | PWR-004, 010 |
| Output | FB R58 95.3 k / R60 22.1 k → 5.31 V (5.15–5.48 V); after D17 **+5V ≈ 4.7–5.1 V** | PWR-010 |
| D17 | Blocks USB back-feed (PWR-011) | PWR-011 |
| Output caps | C24 22 µF on the regulation node; C25 22 µF after D17 for Wi-Fi bursts | PWR-010 |
| L1 | 18 µH; ripple 171 mA at 14.6 V; peak ≈ 0.55 A | PWR-010 |
| EN | R57 953 k / R59 332 k: starts at 4.3–5.3 V | PWR-011 |

Single source: TI SLVSE22B.

### +5V budget

```mermaid
pie showData title +5V peak ≈ 0.60 A (buck limit 0.60 A)
  "ESP32-C6 module + all 3V3 loads (Wi-Fi TX)" : 366
  "GPS module" : 80
  "K1 + K2 coils + LEDs (estimate)" : 80
  "CAN transceiver, dominant" : 70
  "INA180 ×3" : 1
```

| Case | +5V | From 12 V (η 0.85) |
|---|---|---|
| Typical: modem-sleep / Zigbee RX | ≈ 86 / 160 mA | ≈ 40 / 80 mA |
| Peak, no relays | ≈ 0.52 A | ≈ 260 mA |
| Peak, both relays | **≈ 0.60 A, at the limit** | — |

Sources: ESP32-C6 datasheet v1.5 Tab. 5-7…5-11 and u-blox NEO-6. The coil current is estimated.

**CAN VCC margin:** the TCAN1042HV needs VCC ≥ 4.5 V; worst case ≈ 4.65 V. If the margin is short, set R58 ≈ 100 k (rail 5.0–5.4 V).

### Deviations

| Req | Deviation | Decision |
|---|---|---|
| PWR-001 | Pump gate driver U2 collector on `Vin`, not on protected logic | 🔴 Open |
| PWR-008 | Sustained overvoltage limited to 24 V, logic only | 🟢 Accepted |

## 3. Next steps

### Necessary

| ID | Action | Req | Ref |
|---|---|---|---|
| NS-PWR-01 | Bench: −16 V, +16 V, 38 V pulse, 0 V for 5 s with pump on | PWR-002…009 | — |
| NS-PWR-02 | Measure +5V at TP7 with K1+K2 on, Wi-Fi TX and CAN traffic (≥ 4.5 V) | PWR-010 | R2 |
| NS-PWR-03 | Fix ESP reset at pump start (filter after D20) | PWR-005 | #7 |
| NS-PWR-04 | Buck parts: L1 current rating, C22 voltage, C24/C25 effective capacitance | PWR-004, 010 | #6 #8 #9 |
| NS-PWR-05 | Decide: U2 collector on `Vin` (accept or move to `+12V`) | PWR-001 | — |
| NS-PWR-06 | MPPT / DC-DC open-circuit voltage and OVP; does the BMS cut the whole bus? Are the loads in scope? | PWR-006, 008 | OPEN-18 |

### Nice-to-have

| ID | Action | Req |
|---|---|---|
| NS-PWR-07 | Read datasheets: ME6217 LDO, G6K coil current, buck efficiency, TVS leakage vs temperature, SS14 at low current | PWR-010 |
| NS-PWR-08 | Check the B5819WS diode between module VBUS and 5V | PWR-011 |
| NS-PWR-09 | Standby consumption (estimate 40–80 mA from 12 V) | REQ-EL-007 |
