# Xbox Controller

Visualizador en tiempo real para mandos de **Switch** en el escritorio de **Noctalia Shell** (API 51+).

![Vista previa de Nintendo Switch Controller](preview.png)

## Características

- **Visualización en vivo**: Ilumina al instante los botones frontales (`A`, `B`, `X`, `Y`), `LB`/`RB`, `View`, `Menu`, botón `Xbox`, cruceta y pulsaciones de sticks (`L3`/`R3`).
- **Gatillos analógicos (`LT`/`RT`)**: Barras superiores proporcionales que reflejan la presión exacta.
- **Joysticks (`LS`/`RS`)**: Indicadores circulares que siguen la posición X/Y en tiempo real.
- **Sin dependencias externas**: Lee directamente la interfaz estándar `/dev/input/js*` del kernel Linux mediante `python3`, compatible con mandos Xbox Series X|S, Xbox One, Xbox 360 y genéricos XInput (`xpad`, `xone`, `xpadneo`).
- **Integrado con Noctalia**: Se adapta automáticamente a los colores de tu tema (`primary`, `surfaceContainer`, etc.) y permite activar o desactivar el relleno interior del mando.

## Requisitos

- **Noctalia Shell** (API 51 o superior)
- **Python 3** (`python3`, incluido por defecto en Linux)
