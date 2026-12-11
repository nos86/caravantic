# board-h2o · Requirements

[← Board](../README.md)

| # | Area | Covers | Reqs | Next steps (necessary / nice) |
|---|---|---|---|---|
| 01 | [Power](01-power.md) | Input protection, BMS disconnect, 5 V / 3V3 rails | 11 | 6 / 3 |
| 02 | [Actuators](02-actuators.md) | Pump, clean-water valve, grey-water piston, current sensing | 22 | 8 / 6 |
| 03 | [Tank sensing](03-tank-sensing.md) | Clean level (0–190 Ω), clean temperature (DS18B20), grey full probe | 16 | 4 / 4 |
| 04 | [Navigation sensors](04-navigation.md) | Attitude ±1°, heading ±5°, GPS | 8 | 3 / 3 |
| 05 | [Controller, comms & aux I/O](05-controller-comms-aux-io.md) | Pin map, I²C/ADC/expander, camera and Enable Switch relays, opto inputs, CAN, cabin remote | 15 | 5 / 6 |

Each area file has the same three sections:
1. **Requirements:** what, not how.
2. **Sizing (rev. 1):** how, with the requirements that drove each choice.
3. **Next steps:** necessary vs nice-to-have.

## Legend

| Mark | Meaning |
|---|---|
| 🟢 Confirmed | Decided by the user |
| 🟡 Assumed | Design assumption, to be confirmed |
| 🔴 Open | Unresolved |
| Must / Should / Could / Won't | MoSCoW priority |
| [B] | Bench or real-part test |
| `H2O-<AREA>-NNN` | Requirement ID (area: PWR, ACT, TNK, NAV, COM); in tables shortened to `<AREA>-NNN` |
| `NS-<AREA>-NN` | Next-step ID |
| `#n` | GitHub issue |
| `Rn` | Residual point of the frozen spec (2026-11-18) |

## Status

```mermaid
pie showData title 72 requirements
  "Confirmed" : 20
  "Assumed" : 46
  "Open" : 6
```

```mermaid
xychart-beta
  title "Next steps per area (necessary vs nice-to-have)"
  x-axis ["PWR", "ACT", "TNK", "NAV", "COM"]
  y-axis "items" 0 --> 10
  bar [6, 8, 4, 3, 5]
  bar [3, 6, 4, 3, 6]
```

First series = necessary, second = nice-to-have.

## Cross-cutting rules

| Rule | Where |
|---|---|
| Common requirements (supply, MCU, environment, safe state) live in [`docs/frd.md`](../../docs/frd.md) and are linked, not copied | all |
| Protect the **logic**, not the loads; loads rely on external fuses + firmware | [01](01-power.md) |
| No hardware current limiting; overcurrent, stall, interlocks and sequences are in firmware | [02](02-actuators.md) |
| Double faults are not covered by redundant protection (e.g. "I²C stuck + bad limit switch" accepted) | all |
| Safety outputs only on GPIOs without a pull at reset | [05](05-controller-comms-aux-io.md) |

### Safe state (REQ-SW-002)

MCU in reset, GPIO floating or logic unpowered → passive networks only:

| Function | State | Req |
|---|---|---|
| Pump | off | ACT-003 |
| Piston | no current | ACT-026 |
| Valve | still | ACT-015 |
| Level / probe excitation | idle | TNK-005, TNK-024 |
| K1 / K2 relays | off (⚠️ last state after an MCU-only reset) | COM-002, COM-011 |
| CAN | recessive | COM-033 |

## Traceability: old → new IDs

Old `REQ-*` from the former `frd.md` (Italian, up to 2026-12-10):

| Old | New |
|---|---|
| REQ-EL-003 valve | ACT-010…016 |
| REQ-EL-004 piston | ACT-020…026 |
| REQ-EL-005 generic relays | moved to [`board-thunder/frd.md`](../../board-thunder/frd.md) |
| REQ-EL-010 pump drive | ACT-001…003 |
| REQ-EL-011 pump current | ACT-004…006 |
| REQ-EL-012 camera relay | COM-001, 002 |
| REQ-EL-013 opto inputs | COM-020…023, ACT-007, ACT-030 |
| REQ-EL-014 input protection | PWR-001…005 |
| REQ-EL-015 BMS disconnect | PWR-006…009 |
| REQ-EL-016 Enable Switch | COM-010, 011 |
| REQ-IF-001 IMU / magnetometer | NAV-001…005 |
| REQ-IF-002 GPS | NAV-010…012 |
| REQ-IF-003 clean level | TNK-001…006 |
| REQ-IF-004 clean temperature | TNK-010…013 |
| REQ-IF-009 cabin remote | COM-040 |
| REQ-IF-011 grey probe | TNK-020…025 |
| REQ-IF-013 CAN | COM-030…035 |
| IN-AUX2 (REQ-EL-009) | not built in rev. 1 (became the Enable Switch) |
| — (new, from sizing) | PWR-010, PWR-011 |

Old open points:

| Old | Topic | New |
|---|---|---|
| OPEN-04 | Valve and piston measurements | NS-ACT-02, NS-ACT-03 |
| OPEN-05 | Temperature purpose | NS-TNK-05 |
| OPEN-07 | Cabin remote | NS-COM-10 |
| OPEN-13 | Generic relays | board-thunder |
| OPEN-14 | Grey probe measurement | NS-TNK-02 |
| OPEN-15 | Sender measurement | NS-TNK-01 |
| OPEN-16 | Camera current, switch type | NS-COM-04 |
| OPEN-18 | BMS disconnect data | NS-PWR-06 |
| NEW-1 | Pump measurement | NS-ACT-01 |

Frozen-spec IDs (2026-11-18, cited in issues):

| Old | New |
|---|---|
| S-PWR-* | [01](01-power.md) |
| S-PMP-*, S-VLV-*, S-LIN-* | [02](02-actuators.md) |
| S-CLN-*, S-GRY-* | [03](03-tank-sensing.md) |
| S-IMU-*, S-GPS-01 | [04](04-navigation.md) |
| S-AUX-*, S-CAN-* | [05](05-controller-comms-aux-io.md) |
| R1 | NS-COM-06 |
| R2 | NS-PWR-02 |
| R3 | NS-ACT-13 |
| R4 | closed |
| R5 | NS-ACT-04, NS-TNK-03 |
| R6 | NS-COM-01 |
