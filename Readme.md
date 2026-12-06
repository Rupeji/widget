# Widgets para Noctalia Shell 🧩

Colección de widgets de escritorio en tiempo real para **Noctalia Shell** (API 51+).

## 🚀 Instalación general

1. Abre **Noctalia Shell** y ve a la **Tienda de complementos** (o añade este repositorio como fuente de catálogo: `https://github.com/Rupeji/widget`).
2. Busca **Cool Audio Visualizer**, **Xbox Controller**, etc e instálalos.
3. Añade el widget de escritorio que quieras a tu pantalla y personalízalo desde sus ajustes.

---

## 🎵 Cool Audio Visualizer

Visualizador de espectro de audio en tiempo real para el escritorio de **Noctalia Shell** (API 51+), impulsado por **CAVA**.

![Vista previa de Cool Audio Visualizer](cool-audio-visualizer/preview.png)

### ✨ Características

- **64 bandas dinámicas**: Interpolación suave en tiempo real que adapta las 64 frecuencias de CAVA al ancho y grosor de barras que elijas.
- **Totalmente personalizable en vivo**: Ajusta dimensiones, grosor, separación, sensibilidad y colores sin reiniciar el shell.
- **Anclaje flexible**: Configura las barras para crecer hacia arriba (ancladas abajo) o hacia abajo (ancladas arriba).
- **Colores integrados**: Soporta tokens de paleta de Noctalia (`primary`, `secondary`, etc.) o códigos hexadecimales (`#RRGGBB`).
- **Auto-ocultado inteligente**: Se oculta automáticamente tras unos instantes de silencio o pausa para mantener tu escritorio limpio.
- **Multi-idioma**: Disponible en Español e Inglés.

### 📋 Requisitos

- **Noctalia Shell** (API 51 o superior)
- **CAVA** (`cava`) instalado y configurado en tu sistema

### ⚙️ Opciones de configuración

| Opción | Descripción | Por defecto |
| :--- | :--- | :--- |
| **Ancho total (px)** | Ancho del área del visualizador | `1920` |
| **Alto de las barras (px)** | Altura máxima que alcanzan las barras | `180` |
| **Altura del lienzo fijo (px)** | Altura total del contenedor en el escritorio | `600` |
| **Crecer hacia arriba** | Ancla las barras al borde inferior (o superior si se desactiva) | `true` |
| **Grosor de barra (px)** | Ancho individual de cada barra | `6` |
| **Separación entre barras (px)** | Espacio entre barras contiguas | `3` |
| **Sensibilidad (%)** | Ganancia de entrada de CAVA (`10` - `500`) | `100` |
| **Color** | Rol del tema (`primary`, `secondary`) o `#RRGGBB` | `primary` |
| **Ocultar en silencio o pausa** | Oculta el widget cuando no hay reproducción de audio | `true` |

---

## 🕒 Modern Clock

Reloj minimalista de escritorio para **Noctalia Shell** (API 51+), inspirado en **Mond** y `kde_modernclock`.

![Vista previa de Modern Clock](modern-clock/preview.png)

### ✨ Características

- **Tipografía estilo Mond**: Día de la semana en **Anurati** y fecha/hora en **Poppins**
- **Elementos independientes**: Toggles para mostrar u ocultar día, fecha y hora por separado.
- **Idioma Inglés / Español**: Cambia entre inglés y español desde los ajustes del widget.
- **Personalización total**: Formato 12h/24h, segundos opcionales, formato de fecha configurable, tamaños de fuente, espaciado de letras y colores individuales.

### 📋 Requisitos

- **Noctalia Shell** (API 51 o superior)

### ⚙️ Opciones de configuración

| Opción | Descripción | Por defecto |
| :--- | :--- | :--- |
| **Idioma en español** | Muestra días y meses en español (desactivado = inglés) | `false` |
| **Mostrar día / fecha / hora** | Toggles independientes para cada bloque | `true` |
| **Tamaño de fuente (Día / Fecha / Hora)** | Tamaño en píxeles de cada línea | `72` / `19` / `19` |
| **Espaciado entre letras** | Separación entre caracteres de cada bloque | `2` / `1` / `0` |
| **Formato de fecha** | Patrón `strftime` (`%d %B %Y`, `%d %b %Y`, etc.) | `%d %B %Y` |
| **Formato 24 horas** | Cambia entre formato 12h (AM/PM) y 24h | `false` |
| **Mostrar segundos** | Añade los segundos al reloj | `false` |
| **Carácter envolvente de hora** | Símbolo a ambos lados de la hora | `-` |
| **Colores (Día / Fecha / Hora)** | Color independiente para cada texto | `#FFFFFF` |
| **Sombra en el texto** | Activa o desactiva la sombra para mejorar lectura sobre fondos claros | `true` |

---

## 🎮 Cool Controller Visualizer

Visualizador multi-mando en tiempo real para el escritorio de **Noctalia Shell** (API 51+) con auto-detección de hardware, seguimiento táctil en trackpads y soporte multi-jugador.

### ✨ Características

- **5 modelos integrados**: **Xbox**, **Nintendo Switch**, **PlayStation DualSense**, **Flydigi Apex 5/6 Pro** y **Steam Controller (2026)**.
- **Trackpads en vivo**: Muestra el punto de contacto y pulsación en tiempo real en el panel táctil del **DualSense** y en ambos trackpads del **Steam Controller**.
- **Multi-instancia real**: Añade tantos widgets como jugadores; cada instancia reclama un mando distinto automáticamente.
- **Auto-ocultado y notificaciones**: Oculta el widget al desconectar el mando o tras un tiempo de inactividad configurable.
- **Multi-idioma**: Disponible en Español e Inglés.

### 📋 Requisitos

- **Noctalia Shell** (API 51 o superior)
- **Python 3** (`python3`, incluido por defecto en Linux)

---

## 📄 Licencia

Distribuido bajo la licencia **MIT**.
## Créditos

- Ilustraciones vectoriales de **Flydigi Apex** y **Steam Controller (2026)** adaptadas de [Gyro4U](https://github.com/theblack-don/gyro4u) (licencia MIT).
