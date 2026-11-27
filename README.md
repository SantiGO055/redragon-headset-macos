# redragon-headset-macos

**SidetoneBar**: app mínima para la barra de menú de macOS que activa el **monitoreo del micrófono por hardware** (sidetone) en auriculares **Redragon Zeus H510** con placa de sonido USB **C-Media** (`0d8c:0012`, "C-Media Electronics Inc. USB Audio Device").

## Por qué existe

Redragon no tiene software oficial para macOS. En Windows y Linux se puede activar el retorno del micrófono, que permite escucharte a vos mismo en los auriculares sin latencia, pero en macOS no había forma de hacerlo. Por eso hice esta app chiquita.

> Proyecto personal, no oficial, sin relación con Redragon ni C-Media.

> **Compatibilidad:** desarrollada y probada solo con los auriculares **Redragon Zeus H510**. No se probó con otros modelos. Otros auriculares Redragon con la misma placa C-Media (`0d8c:0012`) podrían funcionar, pero no está garantizado.

## Qué hace

- Switch para prender o apagar el retorno del mic.
- Slider de volumen del retorno, de −23 a +8 dB, en pasos de 1 dB.
- Vuelve a aplicar tu configuración cuando conectás la placa y la corrige si macOS la cambia.
- Recuerda tus valores entre sesiones.

No usa drivers, kexts ni system extensions, ni hace falta desactivar SIP.

## Cómo funciona

El chip mezcla el micrófono hacia los auriculares por hardware, en el **Feature Unit 13** (UAC1). Ese camino arranca muteado. El driver de audio de macOS expone el control como "play-through", pero no lo aplica bien: CoreAudio informa que no está muteado cuando en el chip sí lo está.

La app le manda al chip los requests de clase UAC1 directamente por IOKit:

| Acción | bmRequestType | bRequest | wValue | wIndex | Datos |
|---|---|---|---|---|---|
| Leer mute | `0xA1` | `0x81` GET_CUR | `0x0100` | `0x0D00` | 1 byte |
| Leer volumen | `0xA1` | `0x81` GET_CUR | `0x0200` | `0x0D00` | 2 bytes (1/256 dB) |
| Escribir mute | `0x21` | `0x01` SET_CUR | `0x0100` | `0x0D00` | `00` = activo |
| Escribir volumen | `0x21` | `0x01` SET_CUR | `0x0200` | `0x0D00` | ej. `00 08` = +8 dB |

Equivale a `Mic Playback Switch` y `Mic Playback Volume` de ALSA en Linux.

Topología de la placa:

```
IT 1 (USB, 2ch) ───────────────┐
                               ├─► MU 15 ─► FU 9 (vol salida) ─► Auriculares
IT 2 (Mic) ─► FU 13 (retorno) ─┘
IT 2 (Mic) ─► FU 10 (captura + AGC) ─► USB
```

## Instalar

1. Descargá `SidetoneBar-1.0.dmg` de [Releases](https://github.com/SantiGO055/redragon-headset-macos/releases/latest).
2. Abrilo y arrastrá **SidetoneBar** a **Applications**.
3. La primera vez abrila con clic derecho → **Abrir** (ver abajo por qué).
4. Aparece un 🎙️ en la barra de menú. Ahí prendés el monitoreo y ajustás el volumen.

Requiere Mac con Apple Silicon y macOS 14 o superior.

## Compilar

Requiere macOS 14 o superior y las Command Line Tools (`xcode-select --install`).

```sh
./build.sh        # genera SidetoneBar.app
./dmg.sh          # genera SidetoneBar-<versión>.dmg
open SidetoneBar.app
```

Para que abra sola al iniciar sesión, agregala en **Configuración del Sistema → General → Ítems de inicio**.

## Primera apertura (Gatekeeper)

La app tiene firma ad-hoc y no está notarizada, así que la primera vez macOS la bloquea. Abrila con clic derecho → **Abrir**, o:

```sh
xattr -dr com.apple.quarantine /Applications/SidetoneBar.app
```

## Otras placas

Si tu placa tiene otro VID/PID o el retorno está en otro Unit ID, cambiá `VID`, `PID` y `FU` al principio de `uac.c`. El Unit ID lo encontrás en los descriptores de Audio Control: es el Feature Unit cuya fuente es la terminal del micrófono y que alimenta el mixer de salida.
