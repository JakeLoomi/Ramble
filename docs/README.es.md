<h1 align="center"><img src="../assets/logo.svg" height="72" alt="Ramble"></h1>

<p align="center">
  <a href="../LICENSE"><img src="https://img.shields.io/github/license/JakeLoomi/Ramble?style=flat" alt="Licencia"></a>
  <img src="https://img.shields.io/badge/platform-Windows%20%7C%20Mac-lightgrey?style=flat" alt="Plataformas: Windows y Mac">
  <a href="https://github.com/JakeLoomi/Ramble/releases/latest"><img src="https://img.shields.io/github/v/release/JakeLoomi/Ramble?style=flat&sort=semver" alt="Última versión"></a>
  <a href="https://github.com/JakeLoomi/Ramble/releases"><img src="https://img.shields.io/github/downloads/JakeLoomi/Ramble/total?style=flat" alt="Descargas"></a>
</p>

<p align="center">
  <a href="../README.md">English</a> &middot;
  <b>Español</b> &middot;
  <a href="README.fr.md">Français</a> &middot;
  <a href="README.de.md">Deutsch</a> &middot;
  <a href="README.pt.md">Português</a>
</p>

<p align="center">
  Dictado gratuito y de código abierto para Windows y Mac.<br>
  Convierte ideas sueltas en texto limpio, en cualquier app.
</p>

<p align="center">
  <a href="https://github.com/JakeLoomi/Ramble/releases/latest/download/Ramble.exe">Descargar</a> &middot;
  <a href="../CHANGELOG.md">Cambios</a> &middot;
  <a href="https://github.com/JakeLoomi/Ramble/issues">Incidencias</a>
</p>

---

Ramble convierte tu voz en texto limpio en cualquier app. Pulsa un atajo, habla y tus palabras aparecen donde está el cursor, sin los «eh» ni los cambios de idea. Elige entre texto ordenado o palabra por palabra. Funciona con tu propia clave gratuita de Groq, sin cuenta con nosotros, sin suscripción y sin telemetría, y es totalmente de código abierto.

## Descarga

Pega esto en **PowerShell** para instalar Ramble o actualizarlo:

```powershell
irm https://raw.githubusercontent.com/JakeLoomi/Ramble/main/install.ps1 | iex
```

O abre tú mismo [`Ramble.exe`](https://github.com/JakeLoomi/Ramble/releases/latest/download/Ramble.exe). Si Windows avisa de que no está firmado, elige **Más información** y después **Ejecutar de todas formas**.

Necesitas Windows 10 u 11 de 64 bits, un micrófono y una clave gratuita de [Groq](https://groq.com). La configuración te enseña cómo conseguirla.

**Mac:** descarga [`Ramble-Mac.zip`](https://github.com/JakeLoomi/Ramble/releases/latest/download/Ramble-Mac.zip), ábrelo y mueve Ramble a Aplicaciones. Necesitas macOS 15 o posterior. Lee cómo abrirlo la primera vez, y sus atajos, en la [guía para Mac](../mac/README.md) (en inglés).

## Funciones

- **Modo Ramble:** convierte ideas sueltas en algo ordenado (Ctrl + Win)
- **Modo Palabra por palabra:** escribe justo lo que dices, sin los «eh», en inglés (Alt + Win)
- **Modo Traducir:** habla en un idioma y escribe en otro, entre unos 30 (Ctrl + Alt + T)
- **Estilos:** con el formato tal cual lo dices, o de correo, mensaje, prompt de IA o notas. Pulsa Tab mientras hablas para cambiar
- **Tonos:** ninguno, que mantiene tu forma de decirlo, o profesional, cercano o conciso, en cualquier estilo. Pulsa Mayús + Tab para cambiar
- **Grabaciones largas:** habla hasta una hora, se guarda cada 10 minutos
- **Historial:** copia cualquier cosa que hayas dictado
- **Diccionario:** los nombres y términos escritos a tu manera
- **Atajos propios:** cambia cualquiera en Ajustes, en Atajos
- **Tu idioma:** la app en English, Español, Français, Deutsch o Português
- **Controles rápidos:** Esc cancela y Ctrl + Alt + R abre Ramble

## Límites gratuitos

| | Gratis con tu propia clave de Groq |
| --- | --- |
| Cada hora | 1 hora de voz |
| Cada día | 4 horas de voz, 200 grabaciones, 300 usos de retoques con IA |

Cada 10 minutos de una grabación larga cuentan como una. La página **Límites** muestra lo que te queda. [Groq fija estos límites](https://console.groq.com/docs/rate-limits) y puede cambiarlos.

### Comparación con otros planes gratuitos

| Plan gratuito | Ramble | Wispr Flow | Typeless |
| --- | --- | --- | --- |
| Palabras por semana | Unas 40.000 | [5.000 en ordenador](https://docs.wisprflow.ai/articles/4760791189), con aviso desde 2.000 | [No publicado](https://www.typeless.com/pricing), [según se informa, 2.000](https://www.getvoibe.com/resources/typeless-pricing/) |
| Palabras ilimitadas | No se ofrece | [Desde 12 $ al mes](https://wisprflow.ai/pricing) | [Desde 12 $ al mes](https://www.typeless.com/pricing) |
| Funciona en | Windows, Mac | Ordenadores y móviles | Ordenadores y móviles |
| Código abierto | Sí | No | No |

La cifra de Ramble es una estimación nuestra: 200 grabaciones al día de unas 30 palabras. La tuya variará, y las grabaciones más largas dan para más. Groq cuenta por días, así que lo que no uses no se acumula. Precios con pago anual. Comprobado el 25 de diciembre de 2026; todo esto puede cambiar.

## Privacidad

- Ramble solo escucha mientras dictas.
- Tu audio, su texto y las palabras de tu diccionario van a [Groq](https://console.groq.com/docs/your-data), y a ningún otro sitio.
- Tu clave y tu historial se quedan en tu ordenador, cifrados. Los ajustes, el recuento de uso y el diccionario son texto sin cifrar.
- Una vez al día, Ramble pregunta a GitHub el número de la versión más reciente, sin clave ni identificador. Puedes desactivar **Buscar actualizaciones** en Ajustes.
- Las grabaciones se borran en cuanto se transcriben. Si una falla, se guarda sin cifrar para que puedas recuperarla desde el icono junto al reloj.

## Compilar

```powershell
git clone https://github.com/JakeLoomi/Ramble.git
cd Ramble
.\build.bat
```

No hay que instalar nada: usa el compilador que viene con Windows.

## Contribuir

Haz un fork, crea una rama y abre un pull request. Consulta [CONTRIBUTING.md](../CONTRIBUTING.md) (en inglés).

## Licencia

[MIT](../LICENSE). Sin relación con Groq, Wispr Flow ni Typeless.

## Agradecimientos

- [OpenAI Whisper](https://github.com/openai/whisper), [Qwen](https://github.com/QwenLM) y [GPT-OSS](https://github.com/openai/gpt-oss): los modelos que transcriben y ordenan tus palabras
- [Groq](https://groq.com): los ejecuta gratis
- [Geom](https://github.com/ThanosPoulakidas/Geom): la fuente del logotipo
