# board-h2o · Component register (rev. 1)

[← Board](README.md) · Full BOM: [`manufacturing/`](manufacturing/) · Common parts: [`docs/components.md`](../docs/components.md)

**Verification:**

| Mark | Meaning |
|---|---|
| ✅ | Two independent manufacturer sources |
| ☑️ | Manufacturer datasheet, single source |
| ⚠️ | Distributor listing or third-party copy only |
| ❓ | Not read |

Requirement IDs are short for `H2O-*` ([requirements](requirements/README.md)).

## Active and key parts

| Ref | Part (LCSC) | Function | Key data | Source | Ver. | Reqs |
|---|---|---|---|---|---|---|
| U12 | Waveshare ESP32-C6-Zero | MCU, Zigbee/Wi-Fi | 3V3 from on-module LDO ME6217 (800 mA, weak) | ESP32-C6 datasheet v1.5 | ☑️ | COM-*, PWR-010 |
| U17 | TI TPS560430XDBVR (C524782) | 12 → 5 V buck | 600 mA, 4–36 V (38 V abs.), 1.1 MHz | TI SLVSE22B | ☑️ | PWR-004, 010 |
| U18 | Littelfuse 1812L075/24DR (C207065) | Logic PTC | I_hold 0.75 A (0.56 A at 60 °C), V_max 24 V | PolySwitch 1812L (CERN copy) | ☑️ | PWR-005, 006, 008 |
| D21 | SMBJ18A, TECH PUBLIC (C53278468) | Logic TVS | V_WM 18 V, V_C 29.2 V @ 20.6 A, 600 W | Littelfuse + Vishay (V_C Littelfuse only) | ✅ | PWR-003, 004 |
| D17, D20 | SS14, MDD (C2480) | Reverse block / USB back-feed | ≤ 0.5 V drop | — | ❓ | PWR-002, 011 |
| L1 | YJYCOIN YWIF2012-180K (C22447772) | Buck inductor | 18 µH | — | ⚠️ undersized, #6 | PWR-010 |
| Q2, Q5 | NCE NCE6050KA (C96013), TO-252 | Pump / piston low-side switch | 60 V, R_DS(on) ≤ 20 mΩ at 10 V, R_θJC 1.8 °C/W; R_θJA not given | NCE v2.0 | ☑️ | ACT-001, 022 |
| Q6, Q8 | HXY DMP4065S-7-HXY (C6285747) | Valve high-side P-MOS | −40 V, < 85 mΩ at −10 V | LCSC listing (user choice) | ⚠️ | ACT-011 |
| Q1, Q3, Q4, Q7, Q9 | onsemi BSS138LT1G (C82045) | Gate / coil drivers | — | — | ❓ | ACT-*, COM-* |
| U1, U2, U5, U6 | Toshiba TLP293 GB (C77656) | Opto: inputs, pump/piston gate | CTR rank GB | — | ❓ | ACT-001, 022, COM-022 |
| U3, U7, U8 | INA180A2IDBVR, **LX clone** (C48533471) | Shunt amplifiers G = 50 | Gain error ≤ 1 % only for output ≥ 0.5 V; offset ±150 µV at 5 V; **A pinout** | TI SBOS741H (original) + LX datasheet from user | ☑️ | ACT-004, 013, 024 |
| R20, R36, R45, R47, R50 | RALEC LR2512-22R005F4 (C108931) | 5 mΩ shunts | 2512 | — | ❓ | ACT-004, 013, 024 |
| U16 | TI ADS1115IDGSR (C37593) | 4-ch I²C ADC, 0x49 | ±4.096 V → 125 µV/LSB; inputs GND−0.3…VDD+0.3 V | TI SBAS444E | ☑️ | ACT-*, TNK-020 |
| U4 | TI INA219BIDCNT (C2653868) | Clean level, 0x40 | ±40 mV shunt FS; bus pins 26 V abs. | TI SBOS448G | ☑️ | TNK-001…005 |
| R23 | Yageo RT0805BRD073R9L (C136923) | Level shunt | 3.9 Ω ±0.1 %, ±25 ppm/°C | LCSC listing | ⚠️ | TNK-002 |
| U15 | TI PCA9536DGKR (C2649389) | I/O expander, 0x41 | No RESET/INT; power-up inputs with ≈ 100 k pull-up; Output Port = 1111 | TI datasheet | ☑️ | COM-002, 011, 020 |
| U14 | TI TCAN1042HVDRQ1 (C485807) | CAN transceiver | VIO 3–5.5 V, ±70 V bus fault, dominant timeout 1.2–3.8 ms, no silent mode | TI SLLSES7D | ☑️ | COM-030…035 |
| U13 | ST LSM6DSOXTR (C481766) | IMU, 0x6A | Zero-g offset ±20 mg, WHO_AM_I 0x6C | ST DS12814 Rev 3 | ☑️ | NAV-001 |
| U11 | MEMSIC MMC5983MA (C404329) | Magnetometer, 0x30 | ±8 G, 18 bit, axis misalignment 1°/3°; CAP ≥ 10 µF | MEMSIC Rev A | ☑️ | NAV-002 |
| K1, K2 | Omron G6K-2F-Y-TR DC5 (C47190) | Enable Switch / camera relays | Contacts 1 A at 30 VDC; 5 V coil | Omron (coil current not read) | ☑️ | COM-001, 010 |
| K3 | TE RTE24012 (C1524518) | Piston reversing relay | DPDT, 12 V coil 360 Ω, 8 A; **DC inductive rating only 24 V / 2 A** (#10) | TE "RT2 DC and AC" | ☑️ | ACT-022, 023 |
| D1 | BAT54S, baocheng (C51898308) | Probe clamp | V_R 30 V, I_F 200 mA | LCSC listing | ⚠️ | TNK-023 |
| D3, D9, D13, D16 | SS56 (C18199169) | Freewheel | 5 A SMA (rating at 5 A not verified) | — | ❓ | ACT-* |
| D5, D10, D12, D14 | BZT52C12S (C19077447) | Gate clamp 12 V | SOD-323 | — | ❓ | ACT-* |
| D6, D11, D15 | BZT52C3V3 (C19077396) | ADC clamp 3.3 V | SOD-123 | — | ❓ | ACT-024 |
| D2, D4, D7, D8, D18, D19 | 1N4148WS (C22374708) | Coil freewheel, reverse block | V_R 75 V | — | ☑️ | TNK-004, ACT-023 |
| C22 | Yageo CC0805KKX7R8BB475 (C354262) | Buck input 4.7 µF | **25 V**, below TVS V_C 29.2 V (#8) | — | ⚠️ | PWR-004 |
| C24, C25 | Samsung CL21A226MQQNNNE (C5674) | Buck output 22 µF | **6.3 V X5R** at 5.3 V; effective C ≥ 8.3 µF? (#9) | — | ⚠️ | PWR-010 |
| C16 | Samsung CL21A106KAYNNNE (C15850) | MMC5983MA CAP | 10 µF | — | ❓ | NAV-002 |

## Connectors

| Ref | Part | Pins | Reqs |
|---|---|---|---|
| P2, P3, P4, P5 | DORABO DB2ERC-5.08-2P (C430456) | P2 `Vin` · P3 pump · P4 `Vmot` · P5 piston; current rating ❓ (R3) | ACT-001, 020 |
| CN5 | Bossie BX-DGRC-5.08-3P (C49023163) | 1 red · 2 blue · 3 black | ACT-010 |
| CN1, CN2, CN3, CN4, P1 | KEFA KF2EDGR-2.54-2P (C577594) | CN1 Enable Switch · CN2 enabling input · CN3 camera · CN4 level · P1 grey probe | COM-*, TNK-* |
| CN6 | KEFA KF2EDGR-2.54-3P (C577595) | 1 CANL · 2 CANH · 3 GND | COM-030 |
| U9 | JST B4B-XH-A (C594232) | GPS; **footprint wrong (#11)** | NAV-010 |
| U10 | JST B3B-XH-A (C144394) | 1 GND · 2 DQ · 3 VDD | TNK-010 |

## Rejected candidates

| Function | Candidate | Why rejected |
|---|---|---|
| Piston drive | Integrated H-bridges with current sense | Relay + one MOSFET chosen (cheaper, no shoot-through) |
| Piston relays | Hongfa HF3FF; STEIPU ST8N-2A / ST8N-2C; AZ9891J; CIT A102CS; HF115F; AZ934 | Unsuitable rating or two-coil topology; user chose the single-coil RTE24012 (2026-10-14) |
| Piston / pump MOSFET | Infineon IPD50N06S4L-12, VBsemi clones, Diodes DMTH6005LK3 | Not on LCSC or poor data → NCE6050KA |
| Gate driver | TI UCC27517 | Not needed for on/off |
| Clean level | PNP current source, DMMT3906W mirror | Replaced by ratiometric INA219 (2026-10-17) |
| IMU / magnetometer | LSM6DSO, MPU-6050, BMI270, HMC5883L | Replaced by LSM6DSOX; lifecycle; config blob |
| Expander | MCP23017, TCA9536 | 16 bit not needed; TCA9536-A collides with the INA219 at 0x40 |
| CAN | TCAN1042H (no VIO), TJA1051, SN65HVD230 | 5 V RXD into a 3.3 V GPIO; not analysed |
| Valve P-MOS | Diodes DMP4065S-7 (original) | User chose the HXY clone (LCSC) |

Per-part history (datasheet readings, rejected variants) is in git history before 2026-12-11.
