# Cool Controller Visualizer

Visualizador multi-mando en tiempo real para el escritorio de **Noctalia Shell** (API 51+), con detección automática de modelo, soporte multi-jugador y seguimiento táctil en trackpads.

## Mandos soportados

- **Xbox** (Series X|S, One, 360 y genéricos XInput): botones frontales (`A/B/X/Y`), `LB/RB`, gatillos analógicos `LT/RT`, `View`, `Menu`, botón `Xbox`, cruceta y sticks `LS/RS` (`L3/R3`).
- **Nintendo Switch** (Pro Controller y Joy-Con vía `hid-nintendo`): botones `X/Y/A/B`, `L/R`, gatillos `ZL/ZR`, `-`, `+`, `Captura`, `Home`, cruceta, sticks `LS/RS` y nivel de batería.
- **PlayStation DualSense / Edge**: botones `△/○/✕/□`, `L1/R1`, gatillos analógicos `L2/R2`, `Create`, `Options`, `PS`, `Mute`, cruceta, sticks `LS/RS`, batería y **seguimiento táctil + clic en el panel táctil central**.
- **Flydigi Apex 5 / 6 Pro**: controles estándar más botones extra `LM`, `RM` y `M1`–`M4`.
- **Steam Controller (2026)**: botones frontales, bumpers/gatillos, `Steam`, `QAM (•••)`, grips traseros `L4/L5/R4/R5` y **seguimiento táctil + clic en ambos trackpads**.

## Características

- **Auto-detección inteligente**: Cambia automáticamente la ilustración y el mapa de botones según el mando conectado (o permite fijar un modelo manualmente).
- **Soporte multi-jugador**: Puedes añadir varias instancias del widget en el escritorio; cada instancia bloquea su propio mando (`/tmp/noctalia-gamepad-locks`) sin pisarse entre sí.
- **Auto-ocultado configurable**: Se oculta automáticamente cuando no hay ningún mando conectado o tras los segundos de inactividad que elijas.
- **Notificaciones de conexión**: Aviso opcional con nombre del mando y porcentaje de batería al conectarse.
- **Totalmente personalizable**: Colores integrados con la paleta de Noctalia (`primary`, `surface_container_high`, etc.), relleno interior opcional, zona muerta de joysticks y panel de telemetría.

## Requisitos

- **Noctalia Shell** (API 51 o superior)
- **Python 3** (`python3`, incluido por defecto en Linux)

### Permisos opcionales para botones extra (`Flydigi Apex` y `Steam Controller`)

Los controles estándar funcionan sin configuración adicional mediante `/dev/input/js*` y `evdev`. Si quieres que el widget también lea directamente `/dev/hidraw*` para iluminar los botones extra de **Flydigi Apex** (`M1`–`M4`, `LM/RM`) o usar el **Steam Controller** sin Steam abierto, añade esta regla `udev` en `/etc/udev/rules.d/70-noctalia-gamepads.rules`:

```udev
# Flydigi Apex 5 / 6 Pro
SUBSYSTEM=="hidraw", ATTRS{idVendor}=="37d7", ATTRS{idProduct}=="2501", MODE="0664", GROUP="input", TAG+="uaccess"
# Steam Controller (2026)
SUBSYSTEM=="hidraw", ATTRS{idVendor}=="28de", ATTRS{idProduct}=="1302", TAG+="uaccess"
SUBSYSTEM=="hidraw", ATTRS{idVendor}=="28de", ATTRS{idProduct}=="1303", TAG+="uaccess"
SUBSYSTEM=="hidraw", ATTRS{idVendor}=="28de", ATTRS{idProduct}=="1304", TAG+="uaccess"
SUBSYSTEM=="hidraw", ATTRS{idVendor}=="28de", ATTRS{idProduct}=="1305", TAG+="uaccess"
```

Después recarga las reglas y reconecta el mando:

```bash
sudo udevadm control --reload-rules && sudo udevadm trigger
```
