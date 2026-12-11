# 03 · Tank sensing — clean-water level and temperature, grey-water full probe

[← Requirements index](README.md) · Legend: 🟢 Confirmed · 🟡 Assumed · 🔴 Open · **[B]** bench test

```mermaid
flowchart LR
  subgraph Clean water tank
    SND["Level sender<br/>0–190 Ω"]
    TMP["DS18B20"]
  end
  subgraph Grey water tank
    PRB["2-screw probe<br/>(today on DS300 terminal 13)"]
  end
  SND -->|CN4| INA["INA219 · I²C"]
  TMP -->|U10 · 1-Wire| MCU["ESP32-C6"]
  PRB -->|P1| ADS["ADS1115 AIN3 · I²C"]
  INA --> MCU
  ADS --> MCU
```

## 1. Requirements

### Clean-water level

| ID | Requirement | Pri | Status | Acceptance |
|---|---|---|---|---|
| H2O-TNK-001 | Read the level from an automotive float sender, **0–190 Ω** to ground. | Must | 🟢 Confirmed | — |
| H2O-TNK-002 | Monotonic reading over the full travel; error ≤ ±5 % FS after 3-point calibration (empty, half, full). | Must | 🟡 Assumed | [B] |
| H2O-TNK-003 | An open sender is detected. | Should | 🟡 Assumed | [B] |
| H2O-TNK-004 | Input survives 24 V on the sender wire. | Must | 🟡 Assumed | [B] 5 min |
| H2O-TNK-005 | No sender current with the MCU in reset. | Must | 🟡 Assumed | [B] |
| H2O-TNK-006 | JST XH connector. | Must | 🟢 Confirmed | — |

### Clean-water temperature

| ID | Requirement | Pri | Status | Acceptance |
|---|---|---|---|---|
| H2O-TNK-010 | Tank temperature from a **Maxim/ADI DS18B20**, 1-Wire, 3 wires (VDD, DQ, GND). | Must | 🟢 Confirmed | [B] detected by firmware |
| H2O-TNK-011 | Within ±1 °C of a reference; stable with the real cable. | Must | 🟡 Assumed | [B] |
| H2O-TNK-012 | Purpose: monitoring and frost warning in Home Assistant, no automatic action. | Should | 🟡 Assumed | — |
| H2O-TNK-013 | DQ survives 24 V for 5 min. | Won't | 🟢 Confirmed | waived: risk accepted for rev. 1 |

### Grey-water full probe

| ID | Requirement | Pri | Status | Acceptance |
|---|---|---|---|---|
| H2O-TNK-020 | Detect "grey tank full" from the conductive 2-electrode probe now on CBE DS300 terminal 13. | Must | 🔴 Open | [B] full when immersed, empty when dry |
| H2O-TNK-021 | Report full, empty and wiring fault. | Should | 🟡 Assumed | [B] |
| H2O-TNK-022 | Excitation ≤ 0.2 mA; no voltage on the probe at rest (corrosion). | Must | 🟡 Assumed | [B] |
| H2O-TNK-023 | Input survives +24 V and −16 V continuous. | Must | 🟡 Assumed | [B] 5 min |
| H2O-TNK-024 | Probe idle with the MCU in reset. | Must | 🟡 Assumed | [B] |
| H2O-TNK-025 | Threshold tunable in firmware; raw value published to Home Assistant. | Should | 🟡 Assumed | — |

## 2. Sizing (rev. 1)

### Clean-water level — ratiometric INA219

**Why:** the excitation comes from a GPIO and is known only to ±0.3 V. Earlier attempts tried to stabilise it, without success:

| Version | Error |
|---|---|
| Divider | ±5 % FS per ±0.1 V |
| PNP source | ±15 % over temperature |
| Matched PNP mirror | ±2 % simulated |

The fix (user, 2026-10-17) is **to measure the excitation, not stabilise it**: R_s = V_bus · R_sh / V_shunt, independent of the excitation.

```
GP5 ─ D7 1N4148WS ─ R22 300 Ω ─┬─ R23 3.9 Ω ±0.1 % ─┬─ CN4.1 ─ sender ─ CN4.2 ─ GND
R24 100 k to GND             IN+ (U4)          IN− (U4)      U4 INA219BIDCNT, 0x40
```

| Item | Value | Driven by |
|---|---|---|
| R23 Yageo RT0805BRD073R9L | 3.9 Ω ±0.1 %, ±25 ppm/°C (user choice); tolerance enters 1:1 | TNK-002 |
| R22 | Limits current; its tolerance does not matter | TNK-002 |
| D7 (V_R 75 V) | Blocks a wire fault back into the GPIO | TNK-004 |
| R24 | Excitation off in reset (GP5 has no pull) | TNK-005 |
| No clamp on the node | 24 V fault relies on the INA219's 26 V absolute max (2 V margin, −0.3 V min) — **accepted 2026-10-17** | TNK-004 |
| Firmware | PGA /1 (±40 mV), BRNG 0; triggered 12 bit × 8 ≈ 8.6 ms inside a ≈ 15 ms pulse every 5 s; power-down between | TNK-002 |

| Excitation | Sender | I | V_shunt (≤ 40 mV) | V_bus |
|---|---|---|---|---|
| 2.9 V max | 0 Ω | 9.5 mA | 37.2 mV | 0 |
| 2.5 V | 95 Ω | 6.3 mA | 24.4 mV | 0.60 V |
| 2.5 V | 190 Ω | 5.1 mA | 19.7 mV | 0.96 V |
| 2.2 V min | 190 Ω | 4.5 mA | 17.4 mV | 0.85 V |
| any | open | 0 | 0 | = excitation → **open detected** (TNK-003) |

A short to ground is indistinguishable from 0 Ω.

**Expected error** (`../sim/a4_livello/ina219_error.py`, datasheet limits, no calibration, % FS):

| Grade | 25 °C p95 / worst | −25…85 °C p95 / worst |
|---|---|---|
| A | 1.3 / 2.1 | 1.9 / 3.1 |
| **B (fitted)** | **1.1 / 1.6** | **1.5 / 2.3** |

### Clean-water temperature

| Item | Value | Driven by |
|---|---|---|
| DQ | GP20 direct, pull-up R53 4.7 k to 3V3; no series resistor, no clamp | TNK-010, 013 |
| VDD | Straight from 3V3, no protection (**accepted 2026-10-15**) | TNK-010 |
| U10 | JST B3B-XH-A: **1 = GND, 2 = DQ, 3 = VDD** | TNK-010 |
| DS18B20 data | 3.0–5.5 V, ±0.5 °C (−10…85 °C), V_IL ≤ 0.8 V, 750 ms at 12 bit, abs. −0.5…+6 V (third-party copy of Rev 4) | TNK-011 |

### Grey-water probe — pulsed divider

```
GP4 ─ R2 10 k ─┬─ N ─ R3 10 k ─ P1.1 (electrode A)
R7 100 k       ├─ R6 27 k ─ GND
to GND         ├─ C1 100 nF ─ GND
               ├─ D1 BAT54S (clamp to 3V3 / GND)
               └─ ADS1115 AIN3 (PGA ±4.096 V)
                              P1.2 (electrode B) ─ R8 2.2 k ─ GND
```

```mermaid
xychart-beta
  title "Node voltage vs probe resistance (threshold 2.0 V)"
  x-axis ["short", "1k", "10k", "23.5k", "70k", "dry/open"]
  y-axis "V" 0 --> 3
  bar [1.51, 1.55, 1.81, 2.00, 2.21, 2.41]
  line [2.0, 2.0, 2.0, 2.0, 2.0, 2.0]
```

| State | Node voltage | Driven by |
|---|---|---|
| Wiring fault (node at GND) | < 0.5 V | TNK-021 |
| **Full** | 0.5–2.0 V | TNK-020 |
| **Empty** (or open wire) | ≥ 2.0 V | TNK-020 |

Hysteresis ±0.1 V; confirm over 3 readings.

| Item | Value | Driven by |
|---|---|---|
| Pulse | ≈ 50 ms every 5 s (duty ≈ 1 %, 1.8 µA average); ADS1115 at 860 SPS or a single read after settling | TNK-022 |
| Max excitation | 0.18 mA | TNK-022 |
| R3, R8 | Limit a 12/24 V wire fault to ≈ 2 mA; R8 0805 ≈ 65 mW at 12 V (> 16 V exceeds rating) | TNK-023 |
| R6 | Dry level ≈ 2.4 V (legacy ≤ 2.45 V ADC rule; removable with the ADS1115) | TNK-020 |
| R7 | Excitation off in reset (GP4 has no pull) | TNK-024 |
| P1 | KF2EDGR screw terminal, 2.54 mm | TNK-020 |
| D1 | BAT54S, baocheng clone (not verified on the maker's datasheet) | TNK-023 |

**Probe assumptions** (CBE manual: "tank probe with screws SS/P" only; forums, weak source):
- two isolated screws at overflow height;
- water closes the circuit;
- the usual fault is a false "full" from grease film.

### Deviations and accepted limits

| Req | Item | Status |
|---|---|---|
| TNK-006 | CN4 is a KF2EDGR screw terminal (2.54 mm), not JST XH | 🟢 Accepted |
| TNK-004 | No clamp on the level node | 🟢 Accepted |
| TNK-013 | DQ unprotected: a fault > 3.6 V reaches the GPIO and 3V3 | 🟢 Accepted |
| TNK-020 | Only 0.4 V between threshold and dry; open wire reads "empty" | 🟡 Limit |

## 3. Next steps

### Necessary

| ID | Action | Req | Ref |
|---|---|---|---|
| NS-TNK-01 | Measure the sender: empty and full resistance (direction), 2 wires or body to ground, max current, cable length | TNK-001, 002 | OPEN-15 |
| NS-TNK-02 | Measure the DS300 probe: open-circuit voltage (DC/AC, polarity), short-circuit current, resistance in air, immersed and dirty; move the probe or wire it in parallel? | TNK-020 | OPEN-14 |
| NS-TNK-03 | 3-point level calibration; set the grey-probe threshold | TNK-002, 025 | R5 |
| NS-TNK-04 | V_shunt at 0 Ω ≤ 40 mV and ≈ 5 mA at 190 Ω with the GP5 default drive | TNK-002 | — |

### Nice-to-have

| ID | Action | Req | Ref |
|---|---|---|---|
| NS-TNK-05 | Temperature purpose and range; cable length | TNK-012 | OPEN-05 |
| NS-TNK-06 | Read the official DS18B20 datasheet; pull-up for cables > 10 m | TNK-011 | — |
| NS-TNK-07 | ESP32-C6 pad drive data for GP5 (the excitation estimates come from the S3) | TNK-002 | — |
| NS-TNK-08 | Fault tests: 24 V on the sender wire; +24 V / −16 V on the probe | TNK-004, 023 | — |
