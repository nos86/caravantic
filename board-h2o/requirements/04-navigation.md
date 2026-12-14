# 04 · Navigation sensors — attitude, heading, GPS

[← Requirements index](README.md) · Legend: 🟢 Confirmed · 🟡 Assumed · 🔴 Open · **[B]** bench test

**Inherited:** REQ-SW-001 (ESPHome, one MCU per board, [`docs/frd.md`](../../docs/frd.md)).

## 1. Requirements

| ID | Requirement | Pri | Status | Acceptance |
|---|---|---|---|---|
| H2O-NAV-001 | Roll and pitch within **±1°** (levelling with wedges). | Must | 🟢 Confirmed | [B] vs digital level, vehicle still |
| H2O-NAV-002 | Vehicle heading within **±5°** after calibration, with loads off and on. | Must | 🟢 Confirmed | [B] vs reference compass |
| H2O-NAV-003 | Native ESPHome drivers. | Must | 🟢 Confirmed | — |
| H2O-NAV-004 | IMU and magnetometer on the h2o board, magnetometer in a corner far from relays, motors and power cables. | Must | 🟢 Confirmed | [B] field change < 2 µT, loads off vs on |
| H2O-NAV-005 | Heading frozen while loads ≥ ≈ 1 A run; the last valid value is shown. | Should | 🟡 Assumed | — |
| H2O-NAV-010 | External GPS on UART, 4-pole 2.5 mm connector (2 supply + TX/RX). | Must | 🟢 Confirmed | — |
| H2O-NAV-011 | GPS fix with the real module powered from the board. | Must | 🟡 Assumed | [B] |
| H2O-NAV-012 | GPS model, supply, logic levels, baud rate and protocol defined. | Must | 🔴 Open | — |

## 2. Sizing (rev. 1)

### Parts

| Part | Ref | Address | Notes | Driven by |
|---|---|---|---|---|
| ST LSM6DSOX (LGA-14L) | U13 | 0x6A (SA0 = GND) | Accelerometer only, ±2/±4 g; gyro off; CS = 3V3 (I²C) | NAV-001, 003 |
| MEMSIC MMC5983MA (LGA-16) | U11 | 0x30 | CAP pin → C16 10 µF (SET/RESET); SPI_CS = VDDIO | NAV-002, 003 |
| I²C pull-ups | R54/R55 | — | 2.2 k (5 devices, ≈ 0.19 µs rise at 100 pF); TP5/TP6 | NAV-003 |
| GPS connector | U9 | — | JST B4B-XH-A: **1 = +5 V, 2 = module RX ← GP16, 3 = module TX → GP17, 4 = GND** | NAV-010 |
| GPS module | — | — | GY-NEO6MV2 (NEO-6M), 3.3 V UART levels to confirm | NAV-011, 012 |

The parts were frozen by the user on 2026-10-22. MPU-6050 and HMC5883L were excluded for lifecycle reasons (NRND / discontinued).

### Error budget

| Target | Chip limit | Needed |
|---|---|---|
| Roll/pitch ±1° | Accelerometer offset ±20 mg ≈ 1.15° | Zero calibration with the vehicle level |
| Heading ±5° | Axis misalignment 1° typ / 3° max; steel body | Hard/soft-iron calibration (360° turn) + tilt compensation in firmware |

The ESPHome `mmc5983` driver only gives the raw field, so the heading is computed in firmware.

### Magnetometer placement

A 10 A wire at 3 cm makes ≈ 67 µT, more than the horizontal Earth field (≈ 22 µT, from memory). 5° of heading error ≈ 2 µT. So:
- **distance handles relays, inductors and iron;**
- **firmware handles motor currents** (NAV-005).

```mermaid
xychart-beta
  title "Distance from magnetometer U11 (mm, pick&place)"
  x-axis ["CAN xcvr", "U12 module", "L1 / U17 buck", "K1 K2 K3", "Power conn."]
  y-axis "mm" 0 --> 70
  bar [9.5, 26, 52, 54, 64]
```

| Rule | Driven by |
|---|---|
| Corner of the board, ≥ 52 mm from L1/U17, ≥ 54 mm from K1/K2/K3, ≥ 64 mm from power connectors | NAV-004 |
| Unavoidable current tracks routed as go/return pairs | NAV-004 |
| IMU and magnetometer axes aligned; X axis on silkscreen, along the driving direction | NAV-002 |

### Known defect

| Req | Issue | Ref |
|---|---|---|
| NAV-010 | U9 footprint is the NEO-6M module (26 × 35 mm), not the JST connector; schematic correct | #11 |

## 3. Next steps

### Necessary

| ID | Action | Req | Ref |
|---|---|---|---|
| NS-NAV-01 | Calibrate: accelerometer zero (level vehicle), magnetometer hard/soft iron (360° turn) | NAV-001, 002 | — |
| NS-NAV-02 | Field change with each load on vs off (< 2 µT), else freeze the heading during that load | NAV-004, 005 | — |
| NS-NAV-03 | Choose the GPS module; check its supply and 3.3 V levels; wire it around the wrong U9 footprint | NAV-010…012 | #11 |

### Nice-to-have

| ID | Action | Req | Ref |
|---|---|---|---|
| NS-NAV-04 | 3V3 rise time ≤ 5 ms (MMC5983MA requirement) | NAV-002 | — |
| NS-NAV-05 | SDA/SCL rise time at TP5/TP6, all devices on the bus | NAV-003 | — |
| NS-NAV-06 | Check the U13/U11 footprints; LSM6DSOXTR LCSC code | NAV-003 | — |
