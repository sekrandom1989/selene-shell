# Selene

Un shell para [niri](https://github.com/YaLTeR/niri) con la pinta de [Caelestia](https://github.com/caelestia-dots/shell): barra lateral, dashboard, launcher, notificaciones, menú de sesión, pantalla de bloqueo y wallpapers que generan los colores de todo lo demás. Todo en QML, todo con [Quickshell](https://quickshell.org/).

No es un fork de Caelestia y no necesita Hyprland: está escrito desde cero para niri, sin plugins en C++ y sin dependencias raras. Si vienes de Caelestia, los colores y los atajos te van a sonar.

> **No oficial.** No es Caelestia, no está hecho por ellos ni tiene relación con ellos. Al final hay un desglose de qué es suyo y qué no.

> Estado: beta. Sirve para el día a día, faltan un par de paneles.

## Capturas

<p align="center">
  <img src="Screenshots/desktop-selene.png" width="100%" alt="Escritorio: barra, marco y paleta generada desde el wallpaper">
</p>
<p align="center">
  <img src="Screenshots/launcher-selene.png" width="49%" alt="Launcher con búsqueda de aplicaciones">
  <img src="Screenshots/selene-notificacion.png" width="49%" alt="Panel de notificaciones con No molestar">
</p>
<p align="center">
  <img src="Screenshots/selene-dashboard-dashboard.png" width="49%" alt="Dashboard: clima, sesión, calendario, recursos y media">
  <img src="Screenshots/selene-dashboard-media.png" width="49%" alt="Pestaña Media: portada con espectro, línea de tiempo y letras sincronizadas">
</p>
<p align="center">
  <img src="Screenshots/selene-dashboard-performance.png" width="49%" alt="Pestaña Rendimiento: CPU y GPU, memoria, almacenamiento y red">
  <img src="Screenshots/selene-dashboard-weather.png" width="49%" alt="Pestaña Clima: condiciones actuales y pronóstico de 7 días">
</p>
<p align="center">
  <img src="Screenshots/selene-dashboard-wallpapers.png" width="100%" alt="Pestaña de wallpapers del dashboard">
</p>

## Qué trae

- **Barra a la izquierda** con workspaces, ventana activa, bandeja, reloj, red/volumen/batería y el botón de apagado.
- **Un solo marco, no dos piezas.** La banda de la barra y el borde redondeado de tus ventanas son la misma superficie, así que al cambiar de workspace no aparece ninguna costura. En pantalla completa la banda y el borde se van a cero y la ventana usa toda la pantalla.
- **Dashboard** con cinco pestañas: resumen (clima, usuario, calendario, recursos, media), **Media** (portada con espectro de cava, línea de tiempo con seek, shuffle/loop, letras sincronizadas desde LRCLIB), **Rendimiento** (CPU y GPU con blobs que siguen la carga, gauges de memoria y disco, gráfico de red), **Clima** (ahora, más pronóstico de 7 días) y **Wallpapers**.
- **Launcher** con búsqueda y navegación con flechas. Iconos de Papirus por defecto.
- **Portapapeles** en `Mod+Alt+V`: todo lo que copiás, con buscador. Las imágenes y capturas muestran una miniatura real y el texto sus primeras líneas. `Enter` copia, `Del` borra y `Esc` cierra. Un icono aparece en la barra (arriba del reloj) solo mientras hay historial.
- **Notificaciones** propias, agrupadas por aplicación, con No molestar. Los iconos de la barra se animan como los popups cuando cambian.
- **Menú de sesión**: cerrar sesión, apagar, hibernar y reiniciar en una tarjeta centrada sobre un fondo oscurecido. Las flechas se mueven, `Esc` o un clic fuera lo cierra. Y sí, hay un bongocat.
- **Pantalla de bloqueo**: wallpaper desenfocado y una tarjeta centrada. El clima y lo que estés reproduciendo a la izquierda, un reloj grande con la fecha a la derecha y la pastilla de contraseña debajo. Bloquear y desbloquear tienen su animación.
- **Wallpapers** (imágenes o vídeos) con **paleta dinámica**: recolorea el shell, kitty, GTK y niri.
- **Nexus**, el panel de ajustes: apariencia (claro, oscuro o **auto**, que sigue el wallpaper, 12/24 h), notificaciones, sesión, niri (gaps, radio de esquinas, distribución y repetición del teclado), **pantallas** (una vista en miniatura de cada monitor y luego resolución, frecuencia, escala y rotación), **región** (zona horaria, pedida con `pkexec`), **atajos** y acerca de.

La interfaz está en inglés: fechas, calendario, pantalla de bloqueo, mensajes de error y la página de wallpapers.

## Requisitos

- Arch Linux, Artix o algo basado en ellos (probado en Artix + OpenRC). También funciona en Fedora 44/45: `niri` y `quickshell` están en los repos oficiales, `mpvpaper` viene de COPR y `ffmpeg` de RPM Fusion.
- niri ya funcionando. Es el compositor; este shell no lo reemplaza. Si es tu primera vez, la [guía de niri](https://yalter.github.io/niri/) cubre instalación y primer arranque.
- Una sesión Wayland y algo de espacio para los wallpapers que le vayas a meter.

### Paquetes

Primero los repos oficiales, AUR solo cuando el paquete no está ahí. Los nombres de repo cambian según la distro (`galaxy`/`world` en Artix, `extra`/`core` en Arch), así que la tabla solo distingue oficial vs AUR.

| Paquete | Para qué | Origen | ¿Necesario? |
|---|---|---|---|
| `quickshell` | el runtime (`qs`) | oficial | sí |
| `niri` | el compositor | oficial | sí |
| `swaybg` | wallpapers de imagen | oficial | sí |
| `ffmpeg` | frames y miniaturas de wallpapers de vídeo | oficial | sí |
| `imagemagick` | paleta y miniaturas | oficial | sí |
| `networkmanager` | `nmcli`, para el popout de red | oficial | sí |
| `wireplumber` | sesión de audio | oficial | sí |
| `playerctl` | teclas de media y la tarjeta de media | oficial | sí |
| `brightnessctl` | teclas de brillo | oficial | sí |
| `python` | scripts de paleta, recoloreo y atajos | oficial | sí |
| `kitty` | la terminal de `Mod+T` | oficial | sí |
| `fish` | configuración opcional del shell | oficial | sí |
| `curl` | clima y letras | oficial | sí |
| `ttf-jetbrains-mono-nerd` | glifos de la barra y la bandeja | oficial | sí |
| `papirus-icon-theme` | iconos del launcher y la bandeja | oficial | sí |
| `cliphist` | historial del portapapeles | oficial | sí |
| `wl-clipboard` | `wl-copy`/`wl-paste` para el panel del portapapeles | oficial | sí |
| `mpvpaper` | wallpapers de vídeo | **AUR** / COPR en Fedora | sí |
| `ttf-rubik` | la tipografía de la interfaz | **AUR** / Google Fonts | sí |
| `cava` | espectro de la pestaña Media | oficial | recomendado |

`wireplumber` arrastra `pipewire`, pero en Artix/OpenRC nada los arranca por ti: `run.sh` lo hace al iniciar el shell. Si usas apps PulseAudio, añade `pipewire-pulse`. Sin `cava` la pestaña Media simplemente no tiene espectro.

El instalador compila `trizen` si no tienes ningún ayudante de AUR. `ttf-rubik` falla al compilar en algunos sistemas; cuando pasa, baja la fuente variable Rubik desde Google Fonts a `~/.local/share/fonts/rubik` para que el shell no se quede sin tipografía.

En Fedora: `quickshell`, `niri`, `swaybg`, `ImageMagick`, `NetworkManager`, `wireplumber`, `playerctl`, `brightnessctl`, `python3`, `kitty`, `fish`, `curl`, `jetbrains-mono-fonts-all`, `papirus-icon-theme`, `cliphist`, `wl-clipboard` y `cava` están en los repos oficiales. `mpvpaper` viene de COPR (`caoturkey/Celestia`). `ffmpeg` requiere RPM Fusion. `ttf-rubik` se descarga de Google Fonts, igual que en Arch.

## Instalación

```sh
git clone https://github.com/sekrandom1989/selene-shell
cd selene-shell
./install.sh
```

Eso es todo. Pide la contraseña para los paquetes (`sudo`, o `doas` si es lo que usas) y pregunta antes de tocar algo importante. Lo que hace:

1. instala los paquetes que faltan de los repos y después los de AUR (`mpvpaper`, `ttf-rubik`);
2. copia el shell a `~/.config/quickshell/selene` (o lo enlaza con `--link`);
3. crea `~/.config/selene/settings.json`, los directorios de estado y caché, y la entrada de Nexus en el launcher;
4. opcionalmente configura fish (alias, sin saludo, fastfetch), escribe `~/.config/kitty/kitty.conf` para que kitty arranque fish y cargue la paleta, y pone Papirus-Dark + Adwaita-dark en GTK;
5. copia los wallpapers incluidos a tu carpeta de imágenes, si dices que sí (`--wallpapers` / `--no-wallpapers` se saltan la pregunta);
6. escribe `~/.config/niri/config.kdl`. Si ya tienes uno pregunta, guarda un backup y, si dices que no, solo toca la línea de arranque. Después corre `niri validate` y deja tu archivo anterior si falla;
7. se asegura de que dbus, elogind (OpenRC) y NetworkManager estén corriendo, preguntando antes;
8. opcionalmente configura el autoarranque desde tty1;
9. elige un wallpaper y genera la paleta si ya estás en una sesión Wayland.

El instalador detecta la distro (`pacman` o `dnf`) y usa el script de dependencias adecuado. En Fedora, `scripts/deps-fedora.sh` instala desde los repos oficiales, habilita COPR para `mpvpaper` y, opcionalmente, RPM Fusion para `ffmpeg` (recomendado para wallpapers de vídeo).

¿Quieres leerlo antes? Es un `.sh` normal, un paso por sección. ¿Solo quieres saber qué te falta?

```sh
sh scripts/deps.sh --check
```

En Fedora:

```sh
sh scripts/deps-fedora.sh --check
```

Después entra a niri:

```sh
niri-session                       # systemd

dbus-run-session -- niri           # Artix con OpenRC o runit
dbus-run-session -- niri-session   # Artix con dinit
```

`niri-session` solo habla con systemd y dinit; en OpenRC imprime `No systemd or dinit detected` y sale, y por eso el instalador y el autoarranque de tty1 usan `dbus-run-session -- niri`.

¿Ya estás dentro de niri? Cierra sesión y vuelve a entrar. Luego pulsa **`Mod + Shift + D`** (o pega el ratón contra el borde superior), abre **Wallpapers** y elige uno. Los colores se generan solos.

> `Mod` es la tecla Super, la del logo de Windows.

## Cómo se usa

- **Borde superior** → dashboard.
- **Borde derecho** → centro de notificaciones.
- **Logo de la barra** → launcher.
- **Icono de apagado** → menú de sesión.
- **Red / volumen / batería** → popout al pasar el ratón.

### Clima

Open-Meteo. Sin configuración adivina tu ubicación con `ip-api.com`. Para ser explícito, define `SELENE_WEATHER_LOCATION`, como ciudad o como coordenadas:

```sh
export SELENE_WEATHER_LOCATION="Lima"
export SELENE_WEATHER_LOCATION="-12.05,-77.05"
```

### Nexus

`Mod + Shift + N`. Apariencia, notificaciones, sesión, ajustes de niri (gaps, radio, distribución y repetición de teclas), pantallas (resolución, frecuencia, escala y rotación de cada monitor), región (zona horaria), atajos y acerca de.

La página de pantallas lee lo que niri reporta con `niri msg --json outputs` y escribe un bloque `output "NAME" { }` en tu configuración de niri, así que el cambio sobrevive a un reinicio.

Todo lo que cambias se guarda en `~/.config/selene/settings.json` y sobrevive a los reinicios. Borra ese archivo para volver a los valores por defecto.

### Atajos

La página de atajos lee tu bloque `binds` de niri. El lápiz cambia una combinación, la × dos veces la borra, y *Nuevo atajo* añade uno: elige una app (Firefox, kitty, …) o una acción del shell (launcher, dashboard, notificaciones, Nexus, sesión, bloqueo) y pulsa las teclas. `Esc` cancela.

No se escribe nada hasta que `niri validate` dice que sí, así que una combinación inválida u ocupada solo muestra el motivo en la línea de estado. Tu configuración anterior queda como `~/.config/niri/config.base.kdl.bak` y, si usas el modo dividido, `config.kdl` se reconstruye a partir de `config.base.kdl` + `theme.kdl` antes de recargar.

## Wallpapers y colores

El dashboard busca wallpapers en tu carpeta de imágenes: lo que diga `xdg-user-dir PICTURES` o, si no, la primera que exista entre `~/Pictures`, `~/Imagenes`, `~/Imágenes` y `~/Images`.

El repo trae un set pequeño. El instalador pregunta antes de copiarlos; puedes repetirlo cuando quieras:

```sh
sh scripts/install-wallpapers.sh
```

Cambiar el wallpaper recolorea el shell, kitty, GTK y niri:

- `scripts/recolour.py` escribe `kitty/colors.conf` (y hace que `kitty.conf` lo incluya), `gtk-3.0/selene.css` y `gtk-4.0/selene.css` (con `@import url("selene.css")`), y `niri/theme.kdl` (incluido desde `config.kdl`).
- Las apps GTK necesitan reiniciarse para cogerlo. kitty recarga con `SIGUSR1`, niri con `niri msg action load-config-file`.
- Tu elección se recuerda y se vuelve a aplicar al iniciar sesión.
- No salta ninguna notificación al cambiarlo. A propósito.

### Iconos Papirus

Todos los iconos son de Papirus-Dark: filas del launcher, bandeja, notificaciones y la ventana activa. Tres cosas hacen que sea el tema por defecto:

- `scripts/deps.sh` trata `papirus-icon-theme` como obligatorio;
- el instalador escribe `gtk-icon-theme-name=Papirus-Dark` en `~/.config/gtk-3.0/settings.ini` y `gtk-4.0/settings.ini` y lo aplica con `gsettings`;
- `run.sh` exporta `QT_QPA_PLATFORMTHEME=gtk3` cuando está el tema GTK de Qt, para que `Quickshell.iconPath()` resuelva por GTK en vez de caer a `hicolor`.

¿Un `.desktop` sin icono usable? Sale `application-x-executable` en vez de un hueco.

## Opciones del instalador

| Opción | Qué hace |
|---|---|
| `--link` | enlaza el repo en vez de copiarlo (cómodo si vas a tocar el shell) |
| `--no-deps` | no instala paquetes |
| `--no-bootstrap` | no compila `trizen` (Arch) |
| `--rpmfusion` / `--no-rpmfusion` | habilita RPM Fusion en Fedora sin preguntar / no ofrece habilitarlo |
| `--no-icons` | no configura Papirus (el paquete se instala igual) |
| `--wallpapers` / `--no-wallpapers` | copia los wallpapers / no los copies nunca |
| `--fish` / `--no-fish` | escribe `~/.config/fish/config.fish` / no toca fish |
| `--autostart` / `--no-autostart` | arranca niri desde tty1 / no toca tus archivos de login |
| `--no-niri` | no toca tu configuración de niri |
| `--force-niri` | sobrescribe `config.kdl` sin preguntar (igual guarda backup) |
| `--start` / `--no-start` | arranca niri al terminar / no |
| `--yes` | sí a todo menos al autoarranque y a arrancar niri |

Algo conservador para una máquina que ya corre niri:

```sh
./install.sh --no-niri --no-autostart
```

Las partes también se pueden correr sueltas:

```sh
sh scripts/deps.sh            # pacman + AUR
sh scripts/deps.sh --check    # solo informa lo que falta
sh scripts/deps-fedora.sh            # dnf + COPR + RPM Fusion (Fedora)
sh scripts/deps-fedora.sh --check    # solo informa lo que falta
sh scripts/autostart.sh install|status|remove
```

## ¿De verdad instala bien?

`tests/clean-install.sh` corre el instalador contra un `HOME`/`XDG_*` desechable y revisa lo que salió. Sin root y sin riesgo para tu configuración real:

```sh
sh tests/clean-install.sh
```

Instala en una configuración vacía y luego comprueba que estén el shell, el archivo de ajustes, la entrada de Nexus, `kitty.conf` (include de la paleta + fish), `gtk-3.0`/`gtk-4.0` (`selene.css` + `@import`), `niri/config.kdl` (include del tema + línea de arranque, validado) y el bloque de fish, todos con la paleta actual. Después lo corre otra vez para confirmar que una segunda pasada mantiene `shell.qml` y limpia archivos viejos, recolorea con otro wallpaper y comprueba que kitty, GTK y niri lo siguen, y ejecuta el escaneo de apps del launcher.

## Recompilar quickshell tras actualizar Qt

Quickshell se enlaza contra una versión concreta de Qt. Cuando se actualiza `qt6-base`, el `quickshell` instalado sigue apuntando a la anterior, imprime

```
WARN: Quickshell was built against Qt 6.12.0 but the system has updated to Qt 6.12.1 ...
```

y puede morir cuando le dé la gana. El paquete git de AUR no ayuda mientras `git.outfoxxed.me` esté caído, así que compila el tarball de la release: sin git, solo el archivo del mirror de GitHub.

```sh
sh ~/.config/quickshell/selene/scripts/install-quickshell.sh
```

Baja `v0.3.2` de `github.com/quickshell-mirror/quickshell/archive/refs/tags/`, escribe un `PKGBUILD` que usa ese tarball, corre `makepkg -f` e instala con `sudo pacman -U`, reemplazando el paquete del repo. Pásale un tag para compilar otra versión:

```sh
sh scripts/install-quickshell.sh v0.3.2
```

En Fedora, `quickshell` viene del repo oficial; si hay desajuste de Qt, `sudo dnf reinstall quickshell` suele resolverlo. El script `scripts/install-quickshell.sh` es solo para Arch/Artix (usa `makepkg`).

A mano son un directorio, un archivo y dos comandos:

```sh
mkdir -p ~/quickshell-build && cd ~/quickshell-build
curl -fLO https://github.com/quickshell-mirror/quickshell/archive/refs/tags/v0.3.2.tar.gz
```

`PKGBUILD`:

```bash
_pkgname=quickshell
pkgname="$_pkgname-git"
pkgver=0.3.2
pkgrel=1
pkgdesc='Flexible toolkit for making desktop shells with QtQuick'
arch=('x86_64' 'aarch64')
url='https://github.com/quickshell-mirror/quickshell'
options=('!strip')
license=('LGPL-3.0-only')
depends=('qt6-declarative' 'qt6-base' 'jemalloc' 'qt6-svg' 'libpipewire' 'libxcb' 'wayland' 'libdrm' 'mesa' 'cpptrace' 'polkit')
makedepends=('vulkan-headers' 'spirv-tools' 'qt6-shadertools' 'wayland' 'wayland-protocols' 'cli11' 'ninja' 'cmake')
provides=("$_pkgname")
conflicts=("$_pkgname")
source=("quickshell-0.3.2.tar.gz::file://$HOME/quickshell-build/v0.3.2.tar.gz")
sha256sums=('SKIP')

build() {
  cd "quickshell-0.3.2"
  cmake -GNinja -B build -DCMAKE_BUILD_TYPE=RelWithDebInfo \
    -DCMAKE_INSTALL_PREFIX=/usr -DINSTALL_QML_PREFIX=lib/qt6/qml
  cmake --build build
}

package() {
  cd "quickshell-0.3.2"
  DESTDIR="$pkgdir" cmake --install build
  install -Dm644 LICENSE -t "$pkgdir/usr/share/licenses/$_pkgname"
}
```

```sh
makepkg -f
sudo pacman -U quickshell-git-*.pkg.tar.zst
```

El paquete entra en conflicto con el del repo y lo reemplaza, así que después lo que hay que mirar es `pacman -Q quickshell-git`. Reinicia el shell y el aviso desaparece. `scripts/deps.sh` avisa del desajuste en cada ejecución, y `--check` sale con error mientras dure.

## Instalación manual

Si prefieres hacerlo tú:

```sh
sudo pacman -S quickshell niri swaybg ffmpeg imagemagick networkmanager \
  wireplumber playerctl brightnessctl python kitty fish curl \
  ttf-jetbrains-mono-nerd papirus-icon-theme

sudo pacman -S --needed cava pipewire-pulse   # opcional

yay -S mpvpaper ttf-rubik                     # AUR
```

`quickshell`, `ttf-jetbrains-mono-nerd`, `cava` y `kitty` están en `galaxy` de Artix, en `extra` de Arch. Solo `mpvpaper` y `ttf-rubik` son exclusivos de AUR. Si `ttf-rubik` no compila, deja `Rubik[wght].ttf` de [Google Fonts](https://github.com/google/fonts/tree/main/ofl/rubik) en `~/.local/share/fonts/rubik/` y corre `fc-cache -f`.

En Fedora:

```sh
sudo dnf install quickshell niri swaybg ImageMagick NetworkManager \
  wireplumber playerctl brightnessctl python3 kitty fish curl \
  jetbrains-mono-fonts-all papirus-icon-theme cliphist wl-clipboard

sudo dnf install cava   # opcional

sudo dnf copr enable caoturkey/Celestia && sudo dnf install mpvpaper

# ffmpeg (RPM Fusion)
sudo dnf install https://mirrors.rpmfusion.org/free/fedora/rpmfusion-free-release-$(rpm -E %fedora).noarch.rpm
sudo dnf install ffmpeg

# Rubik
mkdir -p ~/.local/share/fonts/rubik
curl -fL -o ~/.local/share/fonts/rubik/Rubik.ttf \
  https://raw.githubusercontent.com/google/fonts/main/ofl/rubik/Rubik%5Bwght%5D.ttf
fc-cache -f ~/.local/share/fonts/rubik
```

Luego copia y añade la línea de arranque:

```sh
mkdir -p ~/.config/quickshell
cp -r . ~/.config/quickshell/selene
```

```kdl
spawn-sh-at-startup "sh ~/.config/quickshell/selene/run.sh"
```

Entra a niri con `dbus-run-session -- niri` en OpenRC (`niri-session` en systemd/dinit). La configuración de referencia completa está en `extras/niri/config.kdl`.

## Rendimiento

En reposo está en torno al 1 % de un núcleo y ~450 MB de RSS con la barra, el marco y el wallpaper funcionando.

El truco es que la barra y el marco son **una sola superficie** a pantalla completa. Es transparente salvo la banda y el borde, y una máscara `Region` hace que todo lo que queda fuera de la banda deje pasar los clics. Así no hay nada que alinear, nada que se separe al cambiar de workspace y nada extra que el compositor tenga que mezclar.

Las esquinas interiores redondeadas son cuatro imágenes pequeñas rotadas, decodificadas de un SVG en línea: van cacheadas, así que no cuestan nada por frame. Las alternativas sí cuestan: un `Canvas` o un `Shape` en ese sitio repinta en cada frame (unos 19 % de un núcleo), y una superficie extra por esquina es otro 1 % cada una. Por eso las esquinas se dibujan así.

Las ventanas ocultas (launcher, dashboard, Nexus, vista previa del bloqueo) apagan sus timers, y las animaciones paran cuando el panel se cierra: la onda de la música en el resumen es la que más se nota. `Weather` consulta cada 30 minutos, `Sys` cada 1,5 segundos.

## Problemas comunes

| Síntoma | Qué hacer |
|---|---|
| No aparece nada al entrar a niri | Abre una terminal, corre `sh ~/.config/quickshell/selene/run.sh` y lee el error. |
| `niri-session` dice `No systemd or dinit detected` | OpenRC/runit: `dbus-run-session -- niri`. |
| `target not found` al instalar | Base de datos de pacman vieja (normal en Artix recién instalado): `sudo pacman -Sy` y repite `./install.sh`. |
| `qs: command not found` | Instala `quickshell`, o compila el tarball con `scripts/install-quickshell.sh`. |
| `Quickshell was built against Qt X but the system has Y` | En Arch: recompílalo con `scripts/install-quickshell.sh` + `pacman -U`. En Fedora: `sudo dnf reinstall quickshell`. Reinicia después. No es inofensivo, puede crashear cuando quiera. |
| Una kitty nueva sigue abriendo bash | `~/.config/kitty/kitty.conf` necesita `shell /usr/bin/fish`. Reinicia kitty (o `pkill -USR1 -x kitty`). |
| Kitty ignora la paleta | `kitty.conf` necesita `include colors.conf`; recarga con `pkill -USR1 -x kitty`. |
| Los bordes de ventana ignoran la paleta | `~/.config/niri/config.kdl` necesita el include de `theme.kdl`; `niri msg action load-config-file`. |
| Las ventanas GTK mantienen colores viejos | Usa Adwaita-dark en los ajustes de `gtk-3.0`/`gtk-4.0` y reinicia la app. |
| Los iconos de la bandeja no hacen nada al clic | Los menús de bandeja se abren con `QsMenuAnchor` (Quickshell 0.3.2); `QsMenuHandle.open()` no existe en esta versión. Revisa que el `Tray.qml` instalado use lo primero. |
| Una app instalada con el shell abierto no sale en el launcher | El launcher reescanea cada vez que se abre, exportes de Flatpak incluidos. Mira que el `.desktop` no tenga `NoDisplay=true`. |
| `An instance of this configuration is already running` | El instalador para el proceso real (`qs -n -c selene`) antes de copiar. Si se queda pegado: `pkill -f -- "qs.*-c selene"` y arranca otra vez. |
| `X is not a type` después de actualizar archivos | Caché de QML a medio escribir: `rm -rf ~/.cache/quickshell/qmlcache` y `sh ~/.config/quickshell/selene/run.sh`. |
| Los iconos del launcher salen genéricos o no salen | Falta Papirus-Dark o el tema GTK de Qt está apagado. Mira `ls /usr/share/icons/Papirus-Dark`; `run.sh` exporta `QT_QPA_PLATFORMTHEME=gtk3`. |
| Los iconos salen como cuadrados | Instala `ttf-jetbrains-mono-nerd` y corre `fc-cache -f`. |
| El texto se ve raro o muy ancho | Falta Rubik: `ttf-rubik`, o deja que `deps.sh`/`deps-fedora.sh` lo baje de Google Fonts. |
| Las teclas de volumen y `wpctl` no hacen nada | PipeWire/WirePlumber no están corriendo. En OpenRC los arranca `run.sh`; revisa `pgrep -a pipewire; pgrep -a wireplumber`. |
| No salen notificaciones | Otro daemon las tiene: `pkill mako; pkill dunst`. |
| No hay wallpaper | Necesitas `swaybg` (imágenes) o `mpvpaper` + `ffmpeg` (vídeo), y haber elegido uno en el dashboard. |
| El wallpaper de vídeo queda en negro | `mpvpaper` y `ffmpeg`, y `mpvpaper` es solo de AUR en Arch. En Fedora, instala `mpvpaper` desde COPR y `ffmpeg` desde RPM Fusion. |
| `ffmpeg` no está y los wallpapers de vídeo no funcionan | En Fedora, `ffmpeg` está en RPM Fusion: `sudo dnf install https://mirrors.rpmfusion.org/free/fedora/rpmfusion-free-release-$(rpm -E %fedora).noarch.rpm` y luego `sudo dnf install ffmpeg` (o deja que `deps-fedora.sh` lo haga). |
| `mpvpaper` no está | En Fedora viene de COPR: `sudo dnf copr enable caoturkey/Celestia && sudo dnf install mpvpaper`. |
| Suspender, reiniciar o apagar no hace nada | `loginctl`/`elogind` no están corriendo. |
| `pkexec` dice `Not authorized` | Ningún agente de polkit respondió. El shell tiene el suyo (`PolkitPrompt.qml`); mira que nada más se haya quedado con la petición y busca `selene-polkit` en el log. |
| Cambiar la zona horaria no hace nada | Corre `scripts/set-timezone.sh` con `pkexec`, necesita `/usr/share/zoneinfo` y permiso de escritura en `/etc/localtime`. Prueba a mano: `pkexec sh ~/.config/quickshell/selene/scripts/set-timezone.sh Europe/Madrid`. |
| La línea de tiempo del dashboard no avanza | Ese reproductor no publica la duración. La barra se queda indeterminada y la duración muestra `--:--`. |

¿Sigue sin salir? Ejecútalo en primer plano y mira el log:

```sh
qs -c selene
```

## Desinstalar

```sh
./uninstall.sh
```

Borra el shell, los ajustes, el estado, la caché, la entrada de Nexus, el bloque de autoarranque de `~/.bash_profile` y `~/.zprofile`, y el bloque de Selene de `~/.config/fish/config.fish`. Ofrece restaurar tu último backup de la configuración de niri.

`--keep-settings` mantiene `settings.json`, `--restore-niri` restaura sin preguntar, `--yes` no pregunta nada.

## Qué es de Caelestia y qué no

Selene copia el aspecto, no el código. Para que quede claro:

| Qué | De dónde sale |
|---|---|
| **Código** | Escrito desde cero en QML. No hay ningún archivo de Caelestia: ellos tienen un plugin en C++, `M3Shapes` y sus propios servicios; Selene no tiene nada de C++. |
| **Diseño, distribución, comportamiento** | Estudiado en el [repo de Caelestia](https://github.com/caelestia-dots/shell) (barra, dashboard, columna de sesión, dock de notificaciones, pestaña Media, popouts) e imitado. |
| **Números** | Tomados de sus valores por defecto para que las proporciones coincidan: botones de sesión de 80 px, panel de notificaciones de 430 px, pestaña Media de ~1000×320, portadas de 200 px, radio de tarjeta de 56 px, escala 16/28/48, los mismos espaciados. |
| **Recursos** | `assets/bongocat.gif` está copiado de su repo y es el único archivo idéntico byte a byte (GPL-3.0). |
| **Letras** | La idea (LRCLIB + marcas LRC) viene de su servicio `Lyrics` en C++; aquí está reimplementada en QML con `curl`. |
| **Paleta** | Con `scripts/palette.py` y `scripts/recolour.py` propios; Caelestia usa matugen. La salida se parece, no es idéntica. |

Si quieres el original, con el plugin en C++, las formas Material y soporte de Hyprland, usa [Caelestia](https://github.com/caelestia-dots/shell).

## Créditos

- [Caelestia](https://github.com/caelestia-dots/shell), por el diseño y el bongocat. Sin relación oficial.
- [niri](https://github.com/YaLTeR/niri) y [Quickshell](https://quickshell.org/), sin los cuales esto no existiría.

## Licencia

GPL-3.0. Caelestia también es GPL-3.0 y Selene reutiliza uno de sus recursos (`assets/bongocat.gif`), así que se mantiene la misma licencia, con la atribución en [Créditos](#créditos).
