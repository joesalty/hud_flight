# HUD Flight (`hud_flight.lua`)

A FlyWithLua top-of-screen HUD bar for X-Plane that displays flight plan progress, estimated departure/arrival times, and live flight telemetry, complete with an in-sim RGBA color editor and persistent settings.

---

## Features

* **Flight & Route Overview:**
  * Displays the active **Flight Number** (`toliss_airbus/init/flight_no`).
  * Shows **Origin** (`sbh/origin`) with estimated off-block/departure time (`OUT <HH:MM>` from `sbh/est_out`) and **Destination** (`sbh/destination`).
  * Renders a **flight progress bar** with a plane position marker spanning from the origin to the destination, calculated from remaining distance (`AirbusFBW/DistToDest`) relative to the initial detected trip distance.
  * Displays remaining **distance** (`NM`) and estimated arrival time (`ETA <HH:MM> Z` from `sbh/est_in`) aligned beneath the destination.
* **Live Flight Telemetry:**
  * **ETE:** Estimated time enroute (`sbh/est_time_enroute`), formatted as `HH:MM`.
  * **ALT:** Indicated pilot altitude (`sim/cockpit2/gauges/indicators/altitude_ft_pilot`) in `ft` with thousands separators.
  * **GS:** Groundspeed (`sim/flightmodel/position/groundspeed`) converted from m/s to `kt`.
  * **V/S:** Vertical speed (`sim/flightmodel/position/vh_ind_fpm`) as a signed integer in `fpm`.
* **Customizable Colors & Persistence:**
  * Includes an ImGui **HUD Flight Colors** configuration window with RGBA sliders for box fill, box border, flight number, main values, labels/units, and progress bar color.
  * Automatically saves changes to `hud_flight.cfg` and provides **Save Config** and **Reset Defaults** buttons.
* **Resilient DataRef Handling:**
  * Lazily scans and caches DataRefs every 60 frames and falls back gracefully (`---`, `--:--`, `N/A`, `ERR`) when an aircraft or SimBrief helper plugin is not loaded.

---

## Requirements

* **X-Plane 11 or X-Plane 12**
* **FlyWithLua NG / NG+**
* **Aircraft / Plugin DataRefs:**
  * Built for ToLiss Airbus aircraft (`toliss_airbus/*`, `AirbusFBW/*`) paired with SimBrief DataRefs (`sbh/*`, e.g., SimBrief Helper / SimBrief Connector).
  * Standard X-Plane telemetry (`ALT`, `GS`, `V/S`) works with any aircraft.

---

## Installation

1. Download or clone this repository.
2. Copy `hud_flight.lua` into your X-Plane FlyWithLua `Scripts` directory:
   ```text
   <X-Plane>/Resources/plugins/FlyWithLua/Scripts/hud_flight.lua
   ```
3. Start X-Plane (or select **Plugins -> FlyWithLua -> Reload all Lua script files** in-sim).
4. On first launch, `hud_flight.cfg` is automatically created in the same `Scripts` folder with default colors.

---

## File List

| File | Location | Description |
| :--- | :--- | :--- |
| `hud_flight.lua` | `Resources/plugins/FlyWithLua/Scripts/` | Main FlyWithLua script containing HUD rendering, DataRef readers, progress tracking, commands/macros, and the ImGui color editor. |
| `hud_flight.cfg` | `Resources/plugins/FlyWithLua/Scripts/` | Auto-generated plain-text configuration file storing normalized (`0.0000`–`1.0000`) RGBA color values across 6 UI elements. |
| `README.md` | Repository root | Documentation, installation instructions, and command/DataRef reference. |

---

## Commands & Macros Reference

### X-Plane Custom Commands
Bind these to any joystick button or keyboard shortcut under **Settings -> Keyboard / Joystick -> `custom/hud_flight`**:

| Command | Description |
| :--- | :--- |
| `custom/hud_flight/toggle` | Show or hide the HUD flight bar (`HUD_FLIGHT_VISIBLE`). |
| `custom/hud_flight/config` | Open the **HUD Flight Colors** ImGui settings window. |

### FlyWithLua Macros
Accessible in-sim from the top menu bar under **Plugins -> FlyWithLua -> FlyWithLua Macros**:

| Macro Name | Action |
| :--- | :--- |
| **Toggle HUD Flight Info** | Toggles the HUD bar on or off. |
| **HUD Flight Color Settings** | Opens the floating RGBA color customization window. |

---

## DataRefs Used

| HUD Field | DataRef | Notes |
| :--- | :--- | :--- |
| **FLIGHT** | `toliss_airbus/init/flight_no` | Flight callsign/number string |
| **Origin** | `sbh/origin` | Departure ICAO code |
| **Destination** | `sbh/destination` | Arrival ICAO code |
| **OUT Time** | `sbh/est_out` | Unix timestamp formatted as UTC `HH:MM` |
| **ETA Time** | `sbh/est_in` | Unix timestamp formatted as UTC `HH:MM Z` |
| **ETE** | `sbh/est_time_enroute` | Enroute duration formatted as `HH:MM` |
| **Distance / Progress** | `AirbusFBW/DistToDest` | Remaining distance in `NM`; drives progress bar fill |
| **ALT** | `sim/cockpit2/gauges/indicators/altitude_ft_pilot` | Pilot indicated altitude (`ft`) |
| **GS** | `sim/flightmodel/position/groundspeed` | Groundspeed converted from `m/s` to `kt` |
| **V/S** | `sim/flightmodel/position/vh_ind_fpm` | Vertical speed (`fpm`) |

---

## Configuration (`hud_flight.cfg`)

All values are clamped between `0.0000` and `1.0000`:

| Element | Keys | Default RGBA |
| :--- | :--- | :--- |
| **Box Fill** | `box_r`, `box_g`, `box_b`, `box_a` | `0.0600`, `0.0900`, `0.1600`, `0.9400` |
| **Box Border** | `border_r`, `border_g`, `border_b`, `border_a` | `0.3000`, `0.9200`, `0.8000`, `0.4200` |
| **Flight No.** | `flt_r`, `flt_g`, `flt_b`, `flt_a` | `0.3000`, `0.9200`, `0.8000`, `1.0000` |
| **Main Values** | `val_r`, `val_g`, `val_b`, `val_a` | `1.0000`, `1.0000`, `1.0000`, `1.0000` |
| **Labels & Units** | `lbl_r`, `lbl_g`, `lbl_b`, `lbl_a` | `0.6500`, `0.7700`, `0.9000`, `0.9500` |
| **Progress Bar** | `prog_r`, `prog_g`, `prog_b`, `prog_a` | `0.3000`, `0.9200`, `0.8000`, `0.9500` |

---

## Troubleshooting

* **HUD is not visible:** Verify `hud_flight.lua` is inside `<X-Plane>/Resources/plugins/FlyWithLua/Scripts/`, reload Lua scripts via **Plugins -> FlyWithLua -> Reload all Lua script files**, and ensure the HUD is toggled on via **Toggle HUD Flight Info** or `custom/hud_flight/toggle`.
* **Route/ETA/Distance shows `N/A` or `--:--`:** Confirm that `sbh/*` and `AirbusFBW/DistToDest` DataRefs exist for your active aircraft and SimBrief integration; the script safely displays fallback text instead of crashing.
* **Colors do not persist:** Check that X-Plane has write permissions for the `FlyWithLua/Scripts` folder where `hud_flight.cfg` is written.
