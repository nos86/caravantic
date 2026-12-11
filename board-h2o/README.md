# board-h2o — water & motion board

[← Project](../README.md)

Controls fresh water, grey water and the drain actuators of the camper (Fiat Ducato X244, Marlin 65G), and carries the attitude/heading/GPS sensors. ESP32-C6-Zero with ESPHome, integrated in Home Assistant over Zigbee (Wi-Fi for OTA).

| Revision | Status |
|---|---|
| **rev. 1** | 🟢 Manufactured (schematic V1.0 2026-11-04, BOM 2026-11-05, pick&place 2026-11-06). Bench validation pending; 9 known PCB issues (#5–#13). |

## Objectives

1. **Water:** switch the pump; protect it from dry running.
2. **Fresh water:** read tank level and temperature; drain it with a motorised valve.
3. **Grey water:** detect "tank full"; drain it with a linear actuator; power the drain camera.
4. **Vehicle:** report attitude (±1°), heading (±5°) and GPS position.
5. **Safety:** every actuator stops when the MCU resets; overcurrent, stall and interlocks handled in firmware.
6. **Expandability:** private CAN bus to future nodes.

## Block diagram

```mermaid
flowchart LR
  subgraph Supply
    VIN["Vin 12 V · P2"]
    VMOT["Vmot actuator rail · P4<br/>(from board-thunder)"]
  end
  subgraph board-h2o
    PWR["Logic protection<br/>+12V → 5 V → 3V3"]
    MCU["ESP32-C6-Zero"]
    SNS["Current sense ×3<br/>INA180 → ADS1115"]
  end
  VIN --> PWR --> MCU
  VIN --> PUMP["Pump · P3"]
  VMOT --> VALVE["Valve · CN5"]
  VMOT --> PISTON["Piston · P5"]
  VMOT --> CAM["Camera relay · CN3"]
  VIN --> ENAOUT["Enable Switch relay · CN1"]
  MCU --> PUMP & VALVE & PISTON
  PUMP & VALVE & PISTON -.-> SNS -.-> MCU
  LVL["Level sender · CN4"] & TMP["DS18B20 · U10"] & PRB["Grey probe · P1"] --> MCU
  IMU["IMU + magnetometer"] & GPS["GPS · U9"] --> MCU
  SW["Enabling switch · CN2"] & RAIL["Rail sense"] --> MCU
  MCU <--> CAN["CAN · CN6"]
```

## Macro requirements

| # | Area | Key figures | Reqs |
|---|---|---|---|
| 01 | [Power](requirements/01-power.md) | 12–14.6 V LFP; logic survives −16 V, +16 V, 38 V transients and BMS disconnect; loads unprotected by design | 11 |
| 02 | [Actuators](requirements/02-actuators.md) | Pump ≤ 5 A / 8 A stall · valve 0.5 A / 2 A · piston ≤ 7 A working, 10 A stall; current measured on all three | 22 |
| 03 | [Tank sensing](requirements/03-tank-sensing.md) | Level 0–190 Ω, ±5 % FS · temperature ±1 °C · grey full / empty / fault | 16 |
| 04 | [Navigation sensors](requirements/04-navigation.md) | Roll/pitch ±1° · heading ±5° · external GPS | 8 |
| 05 | [Controller, comms & aux I/O](requirements/05-controller-comms-aux-io.md) | 2 relay outputs (1 A), 2 opto inputs, CAN 250–500 kbit/s, pin map | 15 |

Full index, status charts and traceability: [`requirements/README.md`](requirements/README.md).

## Connectors

| Ref | Function | Pinout |
|---|---|---|
| P2 | 12 V input (`Vin`) | 1 +, 2 GND |
| P3 | Pump | 1 +, 2 return |
| P4 | Actuator rail (`Vmot`) | 1 +, 2 GND |
| P5 | Piston | 1 A, 2 B |
| CN5 | Valve | 1 red (open), 2 blue (close), 3 black |
| CN1 | Enable Switch output | 1 contact, 2 GND |
| CN2 | Enabling switch input | 1 return, 2 +12V |
| CN3 | Camera power | 1 contact, 2 GND |
| CN4 | Level sender | 1 signal, 2 GND |
| P1 | Grey probe | 1 electrode A, 2 electrode B |
| U10 | DS18B20 | 1 GND, 2 DQ, 3 VDD |
| U9 | GPS | 1 +5 V, 2 RX, 3 TX, 4 GND |
| CN6 | CAN | 1 CANL, 2 CANH, 3 GND |

## Folder

| Path | Content |
|---|---|
| [`requirements/`](requirements/README.md) | Requirements, rev. 1 sizing, next steps |
| [`components.md`](components.md) | Component register |
| [`manufacturing/`](manufacturing/) | Schematic PDF, BOM, pick&place, interactive BOM (rev. 1) |
| [`firmware/`](firmware/) | ESPHome test config (expander map to fix: NS-COM-01) |
| [`sim/`](sim/) | Level-measurement error model and SPICE studies |
| [`../hardware/`](../hardware/) | EasyEDA project (shared), module notes, datasheets |
