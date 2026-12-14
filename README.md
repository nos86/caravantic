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
| [`board-h2o/`](board-h2o/README.md) | [Requirements](board-h2o/requirements/README.md), [components](board-h2o/components.md), [manufacturing](board-h2o/manufacturing/), [firmware](board-h2o/firmware/), [simulations](board-h2o/sim/) |
| [`board-thunder/`](board-thunder/frd.md) | [Requirements](board-thunder/frd.md), [components](board-thunder/components.md), circuit studies, [simulations](board-thunder/sim/) |
| [`docs/`](docs/) | [Common requirements](docs/frd.md), [common components](docs/components.md), revision history |
| [`hardware/`](hardware/) | EasyEDA project, ESP32-C6-Zero module notes, datasheets |
| [`.claude/`](.claude/) | Project hooks, skills and agents for Claude Code |
