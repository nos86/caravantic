# 05 · Controller, communication & aux I/O

[← Requirements index](README.md) · Legend: 🟢 Confirmed · 🟡 Assumed · 🔴 Open · **[B]** bench test

**Inherited** ([`docs/frd.md`](../../docs/frd.md)):

| ID | Summary |
|---|---|
| REQ-SW-001 | ESPHome + Home Assistant; one ESP32-C6-Zero per board; Zigbee primary, Wi-Fi for OTA; no link between boards |
| REQ-SW-002 | Safe state by passive networks only |
| REQ-EL-008 | Opto inputs: active ≥ 8 V, inactive ≤ 2 V, transient-proof |

## 1. Requirements

### Aux outputs

| ID | Requirement | Pri | Status | Acceptance |
|---|---|---|---|---|
| H2O-COM-001 | Grey-drain camera power: N.O. contact, supplied from the actuator line, ≤ 2 A. | Must | 🟡 Assumed | [B] with the real camera |
| H2O-COM-002 | Camera off with the MCU in reset, unpowered or with the GPIO floating. | Must | 🟡 Assumed | [B] |
| H2O-COM-010 | "Enable Switch" output: N.O. contact for LEDs and/or an external power relay, **≤ 1 A** including the relay coil. | Should | 🟢 Confirmed | [B] ≤ 1 A with the real load |
| H2O-COM-011 | Output off with the MCU or the supply off. | Should | 🟡 Assumed | [B] |

### Inputs

| ID | Requirement | Pri | Status | Acceptance |
|---|---|---|---|---|
| H2O-COM-020 | Actuator-rail presence input. | Must | 🟡 Assumed | [B] rail present / absent |
| H2O-COM-021 | Enabling-switch input. | Must | 🟡 Assumed | [B] open / closed |
| H2O-COM-022 | Both inputs opto-isolated. | Must | 🟡 Assumed | — |
| H2O-COM-023 | No false state during motor and valve manoeuvres. | Must | 🟡 Assumed | [B] |

### CAN

| ID | Requirement | Pri | Status | Acceptance |
|---|---|---|---|---|
| H2O-COM-030 | Private CAN between the user's nodes (no vehicle CAN); TX and RX; 250–500 kbit/s; cable ≤ 20 m; common ground, no isolation. | Could | 🟢 Confirmed | [B] 10 min error-free with a second node, 20 m |
| H2O-COM-031 | Classic CAN; 3.3 V logic to the MCU. | Could | 🟡 Assumed | — |
| H2O-COM-032 | Bus survives 24 V continuous on CANH/CANL; ESD protected. | Could | 🟡 Assumed | [B] 5 min |
| H2O-COM-033 | Bus recessive during reset and boot; a stuck TXD releases the bus (dominant timeout). | Could | 🟡 Assumed | [B] TXD forced low |
| H2O-COM-034 | 120 Ω termination selectable by solder (end node or middle node). | Could | 🟢 Confirmed | — |
| H2O-COM-035 | Silent/standby mode selectable. | Won't | 🟢 Confirmed | dropped in rev. 1 |

### Cabin remote

| ID | Requirement | Pri | Status | Acceptance |
|---|---|---|---|---|
| H2O-COM-040 | Interface to a cabin remote for tank draining. **Not in rev. 1.** | Must | 🔴 Open | — |

## 2. Sizing (rev. 1)

### Architecture

```mermaid
flowchart TB
  MCU["U12 ESP32-C6-Zero"]
  MCU -- "GP0–GP5, GP14 (no pull at reset)" --> OUT["Valve · piston · probe/level excitation · pump"]
  MCU -- "GP15" --- ENA["SIG_ENA_SW (U1 opto)"]
  MCU -- "GP16/17 UART" --- GPS["GPS U9"]
  MCU -- "GP20 1-Wire" --- DS["DS18B20 U10"]
  MCU -- "GP21/22 TWAI" --- CAN["TCAN1042HV U14 → CN6"]
  MCU -- "GP18/19 I²C 2.2 k" --- BUS(("I²C"))
  BUS --- IMU["LSM6DSOX 0x6A"] & MAG["MMC5983MA 0x30"] & INA["INA219 0x40"] & EXP["PCA9536 0x41"] & ADC["ADS1115 0x49"]
  EXP --> K1["IO0 → K1 Enable Switch (CN1)"] & K2["IO1 → K2 camera (CN3)"]
  RAIL["SIG_ACT_RAIL (U5 opto)"] --> EXP
```

### Pin map (U12)

| GPIO | Signal | Why here |
|---|---|---|
| GP0 / GP1 | `OUT_VALVE_OPEN` / `OUT_VALVE_CLOSE` | safe pin (no pull at reset) |
| GP2 / GP3 | `OUT_LINEAR_MOTOR_DIR` / `_ENA` | safe pin |
| GP4 | `WASTE_TANK_CMD` | safe pin |
| GP5 | `CLEAN_TANK_CMD` | safe pin; no sender current at boot |
| GP14 | `OUT_PUMP_ENA` | safe pin |
| GP15 | `SIG_ENA_SW` | native, so pump enabling does not depend on I²C |
| GP16 / GP17 | GPS TX / RX (UART0) | ROM logs on GP16 at boot |
| GP18 / GP19 | SDA / SCL | — |
| GP20 | `ONEWIRE` | — |
| GP21 / GP22 | `CAN_TX` / `CAN_RX` | GP21 pull-up keeps the bus recessive |
| GP6, GP7, GP23 | free | spare (back side) |

All 15 edge pins are used.

### PCA9536 expander (U15, no RESET, no INT)

| IO | Signal | Dir |
|---|---|---|
| IO0 | `AUX_CMD` → K1 (Enable Switch, CN1) | out |
| IO1 | `CAM_PWR_CMD` → K2 (camera, CN3) | out |
| IO2 | `SIG_ACT_RAIL` ← U5 | in |
| IO3 | TP1, free | — |

**Safe state (COM-002, 011):**
- **Power-up:** the expander pins float high (weak ≈ 100 k pull-up), but R10/R21 4.7 k hold the BSS138 gates at ≈ 0.15 V, so the relays stay off.
- **Firmware order:** write Output Port = 0 **before** setting the pins as outputs.
- **Accepted exception:** after an MCU-only reset, or with I²C stuck, K1/K2 keep their last state; the firmware writes 0 at boot.

### ADS1115 (U16, ±4.096 V, single-ended, polled)

| Ch | Signal | Clamp |
|---|---|---|
| AIN0 | piston current | D11 3.3 V |
| AIN1 | valve current | D15 3.3 V |
| AIN2 | pump current | D6 3.3 V |
| AIN3 | grey probe | D1 BAT54S |

Each input has 1 kΩ + 100 nF. The Zeners are there because the 5 V INA180s can reach ≈ 4.4 V, above the ADC's VDD + 0.3 V.

A single I²C bus is an accepted compromise (2026-10-23). If it hangs, the board loses currents, level, probe, rail sense and K1/K2 control.

### Relays and inputs

| Item | Value | Driven by |
|---|---|---|
| K1, K2 Omron G6K-2F-Y DC5 | Contacts 1 A at 30 VDC; 5 V coil on `+5V` | COM-001, 010 |
| K2 (camera) | COM on **`Vmot`** → CN3 (1 contact, 2 GND); Q3 BSS138, R18 1 k, R21 4.7 k, D4, LED3 + R12 1.5 k | COM-001, 002 |
| K1 (Enable Switch) | COM on **`Vin`** → CN1 (1 contact, 2 GND); Q1, R9 1 k, R10 4.7 k, D2, LED1 + R4 1.5 k; external relay needs its own freewheel diode | COM-010, 011 |
| `SIG_ACT_RAIL` | `Vmot` → R26 2.2 k → U5 TLP293 LED (D18 antiparallel); pull-up R25 12 k; active low; threshold ≈ 3 V | COM-020, 022 |
| `SIG_ENA_SW` | Switch between `+12V` (CN2.2) and CN2.1 → R5 2.2 k → U1 LED (D19 antiparallel); pull-up R1 12 k; active low; TP9 | COM-021, 022 |

**Firmware use:**
- `SIG_ACT_RAIL` absent → no valve/piston (ACT-030);
- `SIG_ENA_SW` → pump enable (ACT-007).

### CAN

| Item | Value | Driven by |
|---|---|---|
| TI TCAN1042HVDRQ1 (U14), user choice 2026-10-28 | VCC `+5V`, VIO 3V3, STB = GND (normal mode only) | COM-031, 035 |
| Robustness | Bus fault ±70 V, ESD ±16 kV, dominant timeout 1.2–3.8 ms | COM-032, 033 |
| R56 | 120 Ω between CANH/CANL, by solder | COM-034 |
| CN6 | KF2EDGR 2.54 mm: **1 = CANL, 2 = CANH, 3 = GND**; no TVS or choke | COM-030 |
| Firmware | ESPHome `esp32_can` supports the C6 (TWAI via GPIO matrix) | COM-031 |

### Test points

| TP | Signal |
|---|---|
| TP1 | expander IO3 |
| TP2 | 3V3 |
| TP3 | `CAN_TX` |
| TP4 | `CAN_RX` |
| TP5 | SDA |
| TP6 | SCL |
| TP7 | `+5V` |
| TP8 | `Vmot` |
| TP9 | `SIG_ENA_SW` |

### Deviations

| Req | Deviation | Status |
|---|---|---|
| COM-001 | Contacts rated 1 A, not 2 A; enough only if the camera draws ≲ 0.5 A including inrush | 🟢 Accepted |
| COM-022 | Threshold ≈ 3 V instead of ≥ 8 V / ≤ 2 V (REQ-EL-008); no series Zener | 🟢 Accepted (internal signals) |
| COM-021 | The switch cable carries the logic `+12V` off board: a short trips the PTC and the whole logic goes off | 🟡 Risk |
| COM-034 | R56 is in BOM and pick&place, so it is **fitted**; desolder unless end node | 🔴 Open |
| COM-035 | No silent mode | 🟢 Accepted |
| COM-011 | K1/K2 keep their last state after an MCU-only reset | 🟢 Accepted |

## 3. Next steps

### Necessary

| ID | Action | Req | Ref |
|---|---|---|---|
| NS-COM-01 | **Fix `firmware/h2o-test.yaml`**: it uses the old expander map (IO0 switch, IO1 rail, IO2 K1, IO3 K2) and drives an opto input as an output | COM-010, 020, 021 | R6 |
| NS-COM-02 | Check on the scope that the expander write order keeps K1/K2 off at boot | COM-002, 011 | — |
| NS-COM-03 | Decide on R56: keep only on an end node | COM-034 | — |
| NS-COM-04 | Measure the camera current; check the enabling-switch type and voltage | COM-001, 021 | OPEN-16 |
| NS-COM-05 | Inputs: correct states and no false state during motor/valve runs | COM-020…023 | — |

### Nice-to-have

| ID | Action | Req | Ref |
|---|---|---|---|
| NS-COM-06 | Rename `AUX_CMD` / `OUT_AUX` on the schematic to match the Enable Switch | COM-010 | R1 |
| NS-COM-07 | Read the eFuses (`espefuse summary`): GP15 JTAG strapping | COM-021 | — |
| NS-COM-08 | CAN tests: 250/500 kbit/s on 20 m, 24 V on CANH/CANL, TXD stuck low | COM-030…033 | — |
| NS-COM-09 | CAN application protocol, number of nodes, topology | COM-030 | — |
| NS-COM-10 | Cabin remote: Zigbee node, Wi-Fi or other (RS485 is on board-thunder now) | COM-040 | OPEN-07 |
| NS-COM-11 | I²C bus capacitance; drop below 100 kHz on errors | — | — |
