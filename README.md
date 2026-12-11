# Caravantic

On-board system for a camper (Fiat Ducato X244, 2005, 2.3 JTD — Marlin 65G): two boards, each with an ESP32-C6-Zero running ESPHome, integrated in Home Assistant (Zigbee primary, Wi-Fi for OTA). Both run from the 12 V LFP service battery; no direct link between them.

## Boards

| Board | Scope | Status |
|---|---|---|
| [**board-h2o**](board-h2o/README.md) | Pump, fresh-water level/temperature/valve, grey-water probe/piston/camera, attitude + heading + GPS, private CAN | 🟢 **rev. 1** manufactured · bench validation pending |
| [**board-thunder**](board-thunder/frd.md) | Battery shunts (energy), Renogy inverter remote, SDM120 meter on RS485, global relay, cab/cell inputs | 🟡 Design · requirements draft and circuit studies (Italian), no schematic yet |

```mermaid
flowchart LR
  BAT["LFP service battery 12 V"] --> H2O["board-h2o"]
  BAT --> THU["board-thunder"]
  THU -- "actuator rail Vmot<br/>(global relay + 10 A fuse)" --> H2O
  H2O -. Zigbee .-> HA["Home Assistant"]
  THU -. Zigbee .-> HA
```

## Repository

| Path | Content |
|---|---|
| [`board-h2o/`](board-h2o/README.md) | Requirements, components, manufacturing files, firmware, simulations |
| [`board-thunder/`](board-thunder/) | Requirements (`frd.md`), components, circuit studies, simulations |
| [`docs/`](docs/) | Common requirements (`frd.md`), common components, revision history |
| [`hardware/`](hardware/) | EasyEDA project, ESP32-C6-Zero module notes, datasheets |
| [`.claude/`](.claude/) | Project hooks, skills and agents for Claude Code |
