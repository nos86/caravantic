# 02 · Actuators — pump, clean-water valve, grey-water piston

[← Requirements index](README.md) · Legend: 🟢 Confirmed · 🟡 Assumed · 🔴 Open · **[B]** bench test

**Inherited:** REQ-SW-002 (safe state by passive networks only, [`docs/frd.md`](../../docs/frd.md)).

| Actuator | Run | Peak / stall | Current FS | Supply |
|---|---|---|---|---|
| Pump | ≤ 5 A | ≤ 8 A | ≥ 9.8 A | `Vin` |
| Valve | 0.5 A | 2 A | ≥ 2.5 A | `Vmot` |
| Piston | 5 A (limit 7 A) | 10 A | ≥ 12 A | `Vmot` |

All values are design cases (🟡), not measured.

## 1. Requirements

### Pump

| ID | Requirement | Pri | Status | Acceptance |
|---|---|---|---|---|
| H2O-ACT-001 | On/off drive of a 12 V DC water pump: ≤ 5 A run, ≤ 8 A stall, 10–14.6 V, rail peaks up to 38 V. | Must | 🟡 Assumed | [B] with the real pump |
| H2O-ACT-002 | On/off only, no PWM. | Must | 🟡 Assumed | — |
| H2O-ACT-003 | Pump off with the MCU in reset, unpowered or with the GPIO floating. | Must | 🟡 Assumed | [B] all three cases |
| H2O-ACT-004 | Pump current measured 0–8 A, error ≤ ±0.1 A after calibration; output stays ≤ ADC limit at stall. | Must | 🟡 Assumed | [B] vs reference ammeter |
| H2O-ACT-005 | Dry running detected from the current drop. | Must | 🟡 Assumed | [B] with the real pump |
| H2O-ACT-006 | Overcurrent and stall shutdown in firmware; no hardware current limit; external fuse. | Must | 🟢 Confirmed | — |
| H2O-ACT-007 | Pump enabled only while the enabling switch is on (firmware). | Must | 🟢 Confirmed | [B] |

### Clean-water valve

| ID | Requirement | Pri | Status | Acceptance |
|---|---|---|---|---|
| H2O-ACT-010 | Drive a 3-wire motorised valve: black = common, red = open, blue = close; one wire at a time. | Must | 🔴 Open | [B] wiring checked on the real valve |
| H2O-ACT-011 | 0.5 A run, 2 A peak/stall, 10–14.6 V; hold 2 A for the whole manoeuvre (≤ 10 s). | Must | 🟡 Assumed | [B] |
| H2O-ACT-012 | Open and close never energised together; pause between opposite commands. | Must | 🟡 Assumed | — |
| H2O-ACT-013 | Valve current measured: FS ≥ 2.5 A, resolution ≤ 20 mA. | Must | 🟢 Confirmed | [B] |
| H2O-ACT-014 | End of travel detected from the current drop, plus a manoeuvre timeout. | Must | 🟡 Assumed | [B] |
| H2O-ACT-015 | Valve still with the MCU in reset or the GPIO floating. | Must | 🟡 Assumed | [B] |
| H2O-ACT-016 | The valve holds its position on power loss: no fail-safe closing. | Must | 🟡 Assumed | [B] |

### Grey-water piston

| ID | Requirement | Pri | Status | Acceptance |
|---|---|---|---|---|
| H2O-ACT-020 | Bidirectional drive of a 12 V linear actuator **with internal limit switches**. | Must | 🔴 Open | [B] model chosen |
| H2O-ACT-021 | Design case: 5 A run, 10 A stall. | Must | 🟡 Assumed | [B] in-situ peak log |
| H2O-ACT-022 | **Max working current 7 A:** shutdown within 200 ms above 7 A, after inrush blanking. | Must | 🟢 Confirmed | [B] |
| H2O-ACT-023 | Direction never changed under load. | Must | 🟡 Assumed | [B] 1000 cycles |
| H2O-ACT-024 | Current measured: FS ≥ 12 A, resolution ≤ 100 mA; stall and end of travel detected. | Must | 🟢 Confirmed | [B] |
| H2O-ACT-025 | Manoeuvre timeout (≈ 11 s for 152 mm). | Must | 🟡 Assumed | — |
| H2O-ACT-026 | No motor current with the MCU in reset or the GPIO floating. | Must | 🟡 Assumed | [B] |

### All actuators

| ID | Requirement | Pri | Status | Acceptance |
|---|---|---|---|---|
| H2O-ACT-030 | No valve or piston actuation while the actuator rail is absent. | Must | 🟢 Confirmed | [B] |

## 2. Sizing (rev. 1)

### Current-sense chain (all three)

```mermaid
flowchart LR
  S["Shunt<br/>low side"] --> F["Filter<br/>2 × 10 Ω + 100 nF"] --> A["INA180A2<br/>G = 50, +5V"] --> R["1 kΩ + 100 nF<br/>+ 3.3 V Zener"] --> ADC["ADS1115<br/>±4.096 V"]
```

| Channel | Shunt | Sensitivity | FS check | ADC | Driven by |
|---|---|---|---|---|---|
| Pump | R20 5 mΩ | 0.248 V/A | 9.8 A → 2.43 V | AIN2 | ACT-004, 005 |
| Valve | R45+R47+R50, 3 × 5 mΩ | 0.743 V/A | 2.5 A → 1.86 V | AIN1 | ACT-013, 014 |
| Piston | R36 5 mΩ | 0.248 V/A | 12 A → 2.98 V ⚠️ | AIN0 | ACT-022, 024 |

- **Filter of 10 Ω per side:** TI SBOS741H §9.1.3 asks for ≤ 10 Ω; 100 Ω would give −8.3 % gain error (≈ 0.9 % at 10 Ω).
- **Offset:** ±150 µV, i.e. ≈ ±30 mA (5 mΩ) or ±10 mA (15 mΩ), removed by zero calibration. Below ≈ 30–50 mA the reading is not reliable.
- **Resolution:** the ADC LSB is 125 µV, i.e. 0.5 mA at 5 mΩ.
- **INA180A2 (LX clone):** gain is guaranteed only from 0.5 V output, so calibrate gain and offset. Use the **A** pinout.
- **Same 5 mΩ 2512** (RALEC LR2512-22R005F4) on all three channels: one BOM line.

### Pump

```
Vin ─┬─ pump (P3) ─ drain Q2 ─ R20 5 mΩ ─ GND
     └─ D3 SS56 (freewheel)
GP14 → R13 1 k → TLP293 U2 LED │ U2 collector = Vin → R14 1 k → gate Q2 │ R15 47 k + D5 12 V gate–source
```

| Item | Value | Driven by |
|---|---|---|
| Q2 NCE6050KA (TO-252) | R_DS(on) ≤ 20 mΩ at 25 °C (≈ 34 mΩ hot, assumed), T_J max 175 °C | ACT-001 |
| Gate | ≈ 9.5 V at 10 V rail, 11.4 V at 12 V; D5 clamps at 12–12.6 V | ACT-001 |
| Turn-off | τ = R15·C_iss ≈ 125 µs (300–400 µs total), so no PWM | ACT-002 |
| Off state | LED off → R15 discharges the gate | ACT-003 |
| Dissipation | 0.85 W at 5 A, 1.7 W at 7 A | ACT-001 |
| Connectors | P2 = `Vin` input, P3 = pump (1 +, 2 drain) | ACT-001 |

### Clean-water valve

```
Vmot ─ Q6 P-MOS ─ red   (CN5.1) ─┐
Vmot ─ Q8 P-MOS ─ blue  (CN5.2) ─┼─ valve ─ black (CN5.3) ─ 3 × 5 mΩ ─ GND
GP0 → R39 → Q7 BSS138 → R38 2.2 k → gate Q6 │ R37 10 k gate–source │ D12 12 V │ D13 SS56 freewheel
GP1 → R49 → Q9 BSS138 → R46 2.2 k → gate Q8 │ R44 10 k gate–source │ D14 12 V │ D16 SS56 freewheel
```

| Item | Value | Driven by |
|---|---|---|
| Why two high-side switches, not an H-bridge | The valve reverses itself depending on which wire is powered | ACT-010 |
| Q6/Q8 HXY DMP4065S-7-HXY (user choice) | −40 V, R_DS(on) < 85 mΩ at −10 V (LCSC listing only) | ACT-011 |
| V_GS | −Vmot·10/12.2: −9.8 V at 12 V, −8.2 V at 10 V; Zener clamp at −12 V | ACT-011 |
| Stall dissipation | ≈ 0.5 W → T_J ≈ 147 °C (171 °C/W, minimum copper, 60 °C ambient); short stalls only | ACT-011 |
| Interlock | Firmware only; both on = both control wires powered, no short | ACT-012 |
| Off state | R40/R51 47 k keep the drivers off → R37/R44 turn the P-MOS off | ACT-015 |
| Pins | GP0/GP1 have no pull at reset | ACT-015 |

### Grey-water piston

```mermaid
flowchart LR
  VMOT["Vmot"] --> NO1["K3 NO1"] & NC2["K3 NC2"]
  NO1 & NC1["K3 NC1"] --> A["P5.1"]
  NO2["K3 NO2"] & NC2 --> B["P5.2"]
  NC1 & NO2 --> GSW["GND_SW"] --> Q5["Q5 NCE6050KA"] --> SH["R36 5 mΩ"] --> GND["GND"]
  GSW -. "D9 SS56 freewheel" .-> VMOT
```

| K3 coil | P5.1 | P5.2 | Motion |
|---|---|---|---|
| On (NO) | `Vmot` | `GND_SW` | forward |
| Off (NC) | `GND_SW` | `Vmot` | backward |

No dynamic braking.

**Mandatory firmware sequence** (ACT-023):

```mermaid
stateDiagram-v2
  direction LR
  [*] --> ENA_off
  ENA_off --> wait1 : ≥ 20 ms
  wait1 --> K3_switch
  K3_switch --> wait2 : ≥ 20 ms
  wait2 --> ENA_on
  ENA_on --> ENA_off : I > 7 A for 200 ms · timeout · end of travel
```

| Item | Value | Driven by |
|---|---|---|
| Why relay + one MOSFET, not an H-bridge | Direction changes rarely and only at rest; cheaper, no shoot-through | ACT-020 |
| K3 TE RTE24012 | DPDT, single 12 V coil (360 Ω) on `Vmot`, D8 1N4148WS; 8 A continuous; operate ≤ 8.4 V | ACT-022, 023 |
| Direction | GP2 → R28 1 k → Q4 BSS138 (pull-down R29 47 k) → K3 coil | ACT-023, 026 |
| Enable | GP3 → R30 1 k → U6 TLP293 (collector `Vmot`) → R31 1 k → gate Q5; R32 47 k, D10 12 V | ACT-022, 026 |
| Indicator | LED4/LED5 antiparallel on P5, R27 4.7 k | — |
| Connectors | P4 = rail input, P5 = motor | ACT-020 |
| Off state | U6 and Q4 off → no current; K3 at rest ("backward", irrelevant without current) | ACT-026 |
| Shutdown path | Firmware only; the double fault "I²C stuck + bad limit switch" is accepted (2026-10-22) | ACT-022 |

### Deviations and known defects

| Req | Issue | Status |
|---|---|---|
| ACT-024 | 12 A gives 2.98 V, at the knee of the 3.3 V Zener: linear only to ≈ 10 A | 🟡 verify [B] |
| ACT-012 | Interlock in firmware only (the requirement first assumed hardware) | 🟡 confirm |
| ACT-022/023 | K3 contacts: TE rates DC inductive only at 24 V / 2 A | #10 |
| ACT-001, 022 | Q2/Q5: drain copper ≈ 0.36 cm² vs ≥ 6 cm² needed above 5 A (≈ 128–145 °C at 5 A) | #12 |
| ACT-001, 022 | Power tracks ≤ 1.27 mm, no planes | #13 |
| ACT-004, 024 | INA180 IN− not Kelvin: phantom currents between pump and piston | #5 |

## 3. Next steps

### Necessary

| ID | Action | Req | Ref |
|---|---|---|---|
| NS-ACT-01 | Identify and measure the pump at 10 V and 12 V: run, inrush, stall, dry running, pressure switch, fuse | ACT-001, 004, 005 | NEW-1 |
| NS-ACT-02 | Check the valve wiring with a multimeter; measure no-load, run and stall current; behaviour at the limit switches | ACT-010, 011, 016 | OPEN-04 |
| NS-ACT-03 | Choose the piston model with limit switches; log the stall and inrush peaks in situ | ACT-020, 021 | OPEN-04 |
| NS-ACT-04 | Set the firmware thresholds after the measurements (overcurrent, dry running, end of travel) | ACT-005, 006, 014, 022 | R5 |
| NS-ACT-05 | Rework the INA180 references to Kelvin, then zero each channel | ACT-004, 013, 024 | #5 |
| NS-ACT-06 | Measure case temperatures of Q2/Q5 at running current; heatsink if needed | ACT-001, 022 | #12 #13 |
| NS-ACT-07 | K3 on 3 samples: drop across NO/NC at 5 and 7 A, body temperature, 1000 cycles, pull-in at −10 °C | ACT-022, 023 | #10 |
| NS-ACT-08 | Safe state: all actuators off with GPIO floating, in reset and with the MCU off | ACT-003, 015, 026 | — |

### Nice-to-have

| ID | Action | Req | Ref |
|---|---|---|---|
| NS-ACT-09 | Confirm the hardware-free interlock decision | ACT-012 | — |
| NS-ACT-10 | D5 current with the GB rank at ≥ 14 V (≈ 12 mA / 150 mW in SOD-323) | ACT-001 | — |
| NS-ACT-11 | Read the HXY datasheet (V_GSS, R_θJA, SOA, footprint G-S-D); incoming check | ACT-011 | — |
| NS-ACT-12 | Linearity of the piston channel above 10 A | ACT-024 | — |
| NS-ACT-13 | Rating of the DB2ERC 5.08 mm terminals (P2…P5) | ACT-001 | R3 |
| NS-ACT-14 | Pump V_GS ≥ 9 V at 10 V and ≤ 13 V at 16 V; V_DS ≤ 40 V at turn-off | ACT-001 | — |
