<div align="center">

# ✈️ HUD Flight (`hud_flight.lua`)

**A sleek, modern, top-of-screen telemetry & flight progress HUD bar for X-Plane powered by FlyWithLua.**

[![X-Plane](https://img.shields.io/badge/X--Plane-11%20%7C%2012-0078D7?style=for-the-badge&logo=airplane&logoColor=white)](https://www.x-plane.com/)
[![FlyWithLua](https://img.shields.io/badge/FlyWithLua-NG%20%2F%20NG%2B-30EBCC?style=for-the-badge&logo=lua&logoColor=black)](https://forums.x-plane.org/)
[![Aircraft](https://img.shields.io/badge/Aircraft-ToLiss%20Airbus%20%26%20SimBrief-1E293B?style=for-the-badge)](https://toliss.com/)
[![License](https://img.shields.io/badge/License-GPLv3-success?style=for-the-badge)](#)

---

*Real-time route tracking, live progress bar with aircraft marker, UTC departure/arrival times, essential flight telemetry, and an in-sim RGBA theme customizer.*

</div>

## ✨ Overview

**HUD Flight** renders a clean, rounded, semi-transparent status bar at the top center of your X-Plane screen—giving you at-a-glance situational awareness during cruise, climb, and descent without cluttering your cockpit view.

```text
╭──────────┬──────────────────────────────────────────────────┬─────────┬───────────┬─────────┬──────────╮
│  FLIGHT  │ KLAX ━━━━━━━━━━✈─────────────────────────── KJFK │   ETE   │    ALT    │   GS    │   V/S    │
│  AAL123  │ OUT 14:20                    1,240 NM | ETA 19:45 Z │  05:25  │ 35,000 ft │ 482 kt  │   +0 fpm │
╰──────────┴──────────────────────────────────────────────────┴─────────┴───────────┴─────────┴──────────╯
```

---

## 🚀 Key Features

* **🛫 Flight & Route Progress Bar**
  * Displays active **Flight Number** (`toliss_airbus/init/flight_no`).
  * Shows **Origin** (`sbh/origin`) with scheduled/estimated off-block UTC time (`OUT HH:MM`) and **Destination** (`sbh/destination`).
  * Dynamic **route progress track** with a custom aircraft icon that smoothly advances from origin to destination as remaining distance decreases.
  * Displays remaining **Distance to Destination** (`NM`) and **Estimated Time of Arrival** (`ETA HH:MM Z`) right-aligned beneath the destination.
* **📊 Live Flight Telemetry**
  * **ETE:** Estimated time enroute (`HH:MM`).
  * **ALT:** Indicated pilot altitude (`ft`) formatted with thousands separators.
  * **GS:** Groundspeed (`kt`) automatically converted from `m/s`.
  * **V/S:** Vertical speed (`fpm`) with explicit `+` / `-` sign indicators.
* **🎨 In-Sim RGBA Color Customizer & Persistence**
  * Built-in **ImGui Color Settings** floating window with real-time RGBA sliders for every visual element.
  * Auto-saves preferences to `hud_flight.cfg` in your `Scripts` folder, complete with one-click **Save Config** and **Reset Defaults** actions.
* **🛡️ Crash-Safe & Resilient**
  * Lazily scans and caches DataRefs every 60 frames and falls back gracefully (`---`, `--:--`, `N/A`, `ERR`) when DataRefs are uninitialized or an unsupported aircraft is loaded.

---

## 📋 Requirements

| Requirement | Details |
| :--- | :--- |
| **Simulator** | X-Plane 11 or X-Plane 12 |
| **Plugin** | [FlyWithLua NG / NG+](https://forums.x-plane.org/) |
| **DataRef Sources** | **ToLiss Airbus** (`toliss_airbus/*`, `AirbusFBW/*`) + **SimBrief Helper / Connector** (`sbh/*`)<br>*(Note: `ALT`, `GS`, and `V/S` use standard X-Plane DataRefs and work in all aircraft)* |

---

## 📦 Installation

1. **Download** `hud_flight.lua` from this repository.
2. **Place** the file inside your FlyWithLua `Scripts` directory:
   ```text
   <X-Plane>/Resources/plugins/FlyWithLua/Scripts/hud_flight.lua
   ```
3. **Reload Scripts** in X-Plane via **Plugins ➔ FlyWithLua ➔ Reload all Lua script files** (or restart X-Plane).
4. On first run, `hud_flight.cfg` will automatically be generated in the same `Scripts` folder with default colors.

> [!TIP]
> You can bind the HUD toggle command to a spare joystick button or keyboard key so you can hide the bar during screenshots or external views with a single press!

---

## 🗂️ Repository & File Structure

| File | Install Path | Purpose |
| :--- | :--- | :--- |
| `hud_flight.lua` | `Resources/plugins/FlyWithLua/Scripts/` | Core script: HUD renderer, DataRef polling, progress math, commands/macros, and ImGui color editor. |
| `hud_flight.cfg` | `Resources/plugins/FlyWithLua/Scripts/` | Auto-generated plain-text config storing normalized (`0.0000`–`1.0000`) RGBA color values. |
| `README.md` | *Repository Root* | Project overview, setup guide, and technical reference. |

---

## 🎮 Commands & Macros

### X-Plane Custom Commands
Assign these in **Settings ➔ Keyboard / Joystick** under `custom/hud_flight`:

| Command | Description |
| :--- | :--- |
| `custom/hud_flight/toggle` | Show or hide the HUD flight bar (`HUD_FLIGHT_VISIBLE`). |
| `custom/hud_flight/config` | Open the floating **HUD Flight Colors** ImGui settings window. |

### FlyWithLua Macros
Available anytime from the top menu under **Plugins ➔ FlyWithLua ➔ FlyWithLua Macros**:

* **Toggle HUD Flight Info** — Toggles HUD visibility on/off.
* **HUD Flight Color Settings** — Opens the live RGBA color customizer.

---

<details>
<summary><strong>🔌 Technical Reference: DataRefs & Configuration Keys</strong></summary>

### DataRefs Monitored

| HUD Element | DataRef | Format / Conversion |
| :--- | :--- | :--- |
| **FLIGHT** | `toliss_airbus/init/flight_no` | Null-trimmed string |
| **Origin** | `sbh/origin` | Departure ICAO string |
| **Destination** | `sbh/destination` | Arrival ICAO string |
| **OUT Time** | `sbh/est_out` | Unix timestamp ➔ UTC `HH:MM` |
| **ETA Time** | `sbh/est_in` | Unix timestamp ➔ UTC `HH:MM Z` |
| **ETE** | `sbh/est_time_enroute` | Duration ➔ `HH:MM` |
| **Distance / Progress** | `AirbusFBW/DistToDest` | Remaining distance in `NM`; computes route completion `%` |
| **ALT** | `sim/cockpit2/gauges/indicators/altitude_ft_pilot` | Rounded integer `ft` with commas |
| **GS** | `sim/flightmodel/position/groundspeed` | Converted from `m/s` to `kt` (`× 1.943844`) |
| **V/S** | `sim/flightmodel/position/vh_ind_fpm` | Signed integer `fpm` |

### `hud_flight.cfg` Color Keys

All RGBA values are normalized floats clamped between `0.0000` and `1.0000`:

| UI Element | Config Keys | Default RGBA |
| :--- | :--- | :--- |
| **Box Fill** | `box_r`, `box_g`, `box_b`, `box_a` | `0.0600`, `0.0900`, `0.1600`, `0.9400` |
| **Box Border** | `border_r`, `border_g`, `border_b`, `border_a` | `0.3000`, `0.9200`, `0.8000`, `0.4200` |
| **Flight Number** | `flt_r`, `flt_g`, `flt_b`, `flt_a` | `0.3000`, `0.9200`, `0.8000`, `1.0000` |
| **Main Values** | `val_r`, `val_g`, `val_b`, `val_a` | `1.0000`, `1.0000`, `1.0000`, `1.0000` |
| **Labels & Units** | `lbl_r`, `lbl_g`, `lbl_b`, `lbl_a` | `0.6500`, `0.7700`, `0.9000`, `0.9500` |
| **Progress Bar** | `prog_r`, `prog_g`, `prog_b`, `prog_a` | `0.3000`, `0.9200`, `0.8000`, `0.9500` |

</details>

---

## 🛠️ Troubleshooting

* **HUD does not appear:** Ensure `hud_flight.lua` is placed directly inside `<X-Plane>/Resources/plugins/FlyWithLua/Scripts/` (not inside `Scripts (disabled)`), reload scripts, and check that **Toggle HUD Flight Info** is enabled.
* **Route, ETA, or Distance shows `N/A` or `--:--`:** Verify that your ToLiss aircraft is loaded and your SimBrief connector plugin is populating the `sbh/*` DataRefs.
* **Color changes reset after restart:** Make sure X-Plane has write permissions to the `FlyWithLua/Scripts/` directory so `hud_flight.cfg` can be saved.

---

<div align="center">
  <sub>Built for X-Plane & FlyWithLua • Safe landings! 🛬</sub>
</div>
