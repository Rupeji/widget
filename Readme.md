# Audio Molon 🎵

Visualizador de espectro de audio en tiempo real para el escritorio de **Noctalia Shell** (API 51+), impulsado por **CAVA**.

![Vista previa de Audio Molon](audio-molon/preview.png)

## ✨ Características

- **64 bandas dinámicas**: Interpolación suave en tiempo real que adapta las 64 frecuencias de CAVA al ancho y grosor de barras que elijas.
- **Totalmente personalizable en vivo**: Ajusta dimensiones, grosor, separación, sensibilidad y colores sin reiniciar el shell.
- **Anclaje flexible**: Configura las barras para crecer hacia arriba (ancladas abajo) o hacia abajo (ancladas arriba).
- **Colores integrados**: Soporta tokens de paleta de Noctalia (`primary`, `secondary`, etc.) o códigos hexadecimales (`#RRGGBB`).
- **Auto-ocultado inteligente**: Se oculta automáticamente tras unos instantes de silencio o pausa para mantener tu escritorio limpio.
- **Multi-idioma**: Disponible en Español e Inglés.

## 📋 Requisitos

- [Noctalia Shell](https://github.com) (API 51 o superior)
- **CAVA** (`cava`) instalado y configurado en tu sistema

## 🚀 Instalación

1. Abre **Noctalia Shell** y ve a la **Tienda de complementos** (o añade este repositorio como fuente de catálogo: `https://github.com`).
2. Busca **Audio Molon** e instálalo.
3. Añade el widget de escritorio **Audio Molon** a tu pantalla y personalízalo desde sus ajustes.

## ⚙️ Opciones de configuración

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

## 📄 Licencia

Distribuido bajo la licencia **MIT**.
