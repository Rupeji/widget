# Cool Controller Visualizer

A sleek, real-time desktop gamepad visualizer widget for **Noctalia Shell** (API 59+). Supports multiple controllers simultaneously with auto-detection, live analog/digital input overlays, segmented battery indicator, click-to-rumble feedback, and full theme color integration.

## Supported Controllers

- **Xbox** (Xbox One, Xbox Series X|S, generic XInput gamepads)
- **Nintendo Switch** (Switch Pro Controller, Joy-Con grip)
- **PlayStation DualSense & DualSense Edge** (buttons, analog triggers, D-pad, touchpad touch/click)
- **Flydigi Apex 5 / 6 Pro** (standard controls + back paddles `M1–M4` and top buttons `LM/RM` via HID)
- **Steam Controller (2026)** (buttons, analog triggers, dual trackpads, grip buttons `L4/L5/R4/R5` and QAM via HID)

## Features

- **Real-time Visual Overlay:** Analog stick positions, progressive analog trigger fills, D-pad, face buttons, shoulders, and trackpad touch points rendered directly over clean vector illustrations.
- **Unified Bottom Input Panel:** Consistent, symmetrical 5-row layout across all controllers (shoulders & triggers with fixed-width percentage readouts, D-pad & face buttons, system & stick clicks, extra paddles/trackpads, and fixed-width `LS`/`RS` coordinates).
- **Segmented Battery Indicator & Universal Readout:** Vertical 4-segment battery icon with color thresholds and smooth charging pulse animation, backed by `/sys/class/power_supply`, BlueZ (`org.bluez.Battery1`), and direct HID battery reports.
- **Click-to-Rumble Test:** Click directly on the controller illustration to trigger a short haptic rumble (`evdev` force-feedback or Steam HID) to identify which controller is bound to each widget instance.
- **Multi-Controller Support:** Add multiple instances of the desktop widget to track Player 1, Player 2, etc. simultaneously using per-device locks.
- **Smart Visibility & Notifications:** Automatically hide when disconnected or after a configurable idle timeout, plus optional desktop notifications on connect.
- **Full Theme Customization:** Uses Noctalia theme tokens (`primary`, `surface`, `on_surface`, etc.) or custom hex colors for outlines, body fill, grip shading, and active input highlights.

## Requirements

- **Noctalia Shell** (Plugin API `59` or newer)
- **Python 3** (standard library only — zero external Python dependencies)
- **Linux permissions:** Read/write access to `/dev/input/js*`, `/dev/input/event*`, and `/dev/hidraw*` (usually granted automatically via `uaccess` / `input` group)

## Installation

1. Copy the `cool-controller-visualizer` folder into your Noctalia plugins directory:
   ```bash
   cp -r cool-controller-visualizer ~/.config/noctalia/plugins/
   ```
2. Reload Noctalia configuration:
   ```bash
   noctalia msg config-reload
   ```
3. Open **Desktop Widgets** in Noctalia Settings and add **Cool Controller Visualizer** to your desktop.

## Settings

| Setting | Default | Description |
| :--- | :--- | :--- |
| **Controller visual model** | `Auto` | Auto-detects the connected controller or forces a specific visual layout (`xbox`, `switch`, `steam`, `dualsense`, `apex`). |
| **Preferred device index** | `0` | Target `/dev/input/jsN` index (`0` automatically picks the first available controller). |
| **Hide when disconnected** | `true` | Hides the desktop widget completely when no controller is connected. |
| **Hide after inactivity (sec)** | `0` | Hides the widget after `N` seconds with no input (`0` disables idle hiding). |
| **Notify on connect** | `false` | Sends a desktop notification with the controller name and battery level when connected. |
| **Hide joystick drift** | `false` | Applies a 10% center deadzone when enabled to filter minor stick drift; shows raw stick input when off. |
| **Controller width (px)** | `260` | Scales the controller illustration width while keeping proportions intact. |
| **Fill controller interior** | `true` | Enables body and shaded grip fills inside the vector outline. |
| **Outline / Body / Highlight colors** | Theme tokens | Accepts Noctalia color tokens (`primary`, `on_surface`, etc.) or hex codes (`#E8EBEF`). |
| **Show buttons and axes panel** | `true` | Toggles the unified bottom readout panel (triggers, buttons, extras, and `LS`/`RS` coordinates). |
| **Show battery** | `true` | Displays battery percentage and charging status in the status line. |
| **Show vertical battery bar** | `true` | Displays the compact 4-segment battery icon beside the controller illustration. |
| **Show connection status** | `true` | Displays the connection indicator dot, device name, and battery summary at the bottom. |

## Troubleshooting

- **Extra paddles (`M1–M4`) or Steam Controller inputs not responding:** Ensure your user has read/write permission on `/dev/hidraw*`. If needed, add a udev rule (`MODE="0660", GROUP="input", TAG+="uaccess"`) for your controller's vendor ID (`37d7` for Flydigi, `28de` for Valve) and reload udev rules (`sudo udevadm control --reload-rules && sudo udevadm trigger`).
- **Click-to-rumble does not vibrate:** Verify that `/dev/input/event*` (or `/dev/hidraw*` for Steam Controller) is writable by your user and that the controller supports force-feedback.
