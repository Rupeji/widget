# Nintendo Switch Controller

Visualizador en tiempo real y monitor de batería para mandos de **Nintendo Switch** en el escritorio de **Noctalia Shell** (API 51+).

![Vista previa de Nintendo Switch Controller](preview.png)

## Características

- **Visualización en vivo**: Ilumina al instante los botones frontales de Nintendo (`X`, `Y`, `A`, `B`), `L`/`R`, gatillos `ZL`/`ZR`, `-` (Minus), `+` (Plus), `Captura`, `Home`, cruceta direccional y pulsaciones de sticks (`L3`/`R3`).
- **Joysticks (`LS`/`RS`)**: Indicadores circulares que siguen la posición X/Y en tiempo real con zona muerta configurable.
- **Nivel de batería en vivo**: Muestra el porcentaje de carga y el estado de carga (`⚡`) tanto por Bluetooth como por cable USB mediante `/sys/class/power_supply/`.
- **Sin dependencias externas**: Lee directamente la interfaz estándar `/dev/input/js*` del kernel Linux mediante `python3` (`hid-nintendo`), filtrando automáticamente mandos Nintendo Switch Pro y Joy-Con.
- **Integrado con Noctalia**: Se adapta automáticamente a los colores de tu tema (`primary`, `surfaceContainer`, etc.) y permite activar o desactivar el relleno interior y el sombreado de las empuñaduras.

## Requisitos

- **Noctalia Shell** (API 51 o superior)
- **Python 3** (`python3`, incluido por defecto en Linux)
