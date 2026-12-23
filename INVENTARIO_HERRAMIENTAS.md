# Inventario de herramientas MacOptimizer

Todas viven en `~/MacOptimizer/scripts/`. Son Bash puro; la mayoría no necesita
`sudo`. La columna **Linux** indica cómo replicarlas en Ubuntu Server.

## 1. Núcleo y programación

| Script | Qué hace | Salida | Equivalente Linux |
|---|---|---|---|
| `mac-optimizer-agent.sh` | Agente central. Comandos: `status`, `audit`, `report`, `optimize [--dry-run]`, `perms`, `help`. Orquesta el resto y escribe en `logs/` y `reports/`. | Texto estructurado por secciones | Portar el agente directamente; cambiar las llamadas específicas de macOS (ver guía) |
| `mac-schedule.sh` | Programa las tareas con launchd: `list`, `enable`, `disable`, `run <tarea>`. Tareas: `audit` semanal, `health` diaria, `monthly` mensual. | Estado de cada tarea | Sustituir launchd por **systemd timers** (plantillas en `systemd/`) |
| `mac-ext-path.sh` | Detecta el disco externo por contenido (`MacOptimizer/archive`) y devuelve su ruta aunque cambie de nombre. | Una ruta | En Linux: `findmnt` + búsqueda de `MacOptimizer/archive`; o variable `MACOPT_ARCHIVE` |

## 2. Almacenamiento

| Script | Qué hace | Salida | Equivalente Linux |
|---|---|---|---|
| `mac-storage-health.sh` | Estado de salud: disco interno, iCloud, externo, symlinks rotos. Registra histórico en `reports/disk-history.csv`. | Informe de secciones | `df -h`, `lsblk`, `find -L ... -type l`; guardar CSV igual |
| `mac-integrity-check.sh` | Verifica archivos movidos (externo + iCloud) frente a los backups. | OK/FAIL por archivo | `sha256sum -c` con manifiesto; misma idea |
| `mac-large-files.sh [min]` | Busca archivos grandes (por defecto `500M`) y permite moverlos al archivo externo (cuarentena). | Lista con tamaños | `find / -xdev -type f -size +500M`; mover a un directorio de archivo |
| `mac-suggest.sh [días] [MB]` | Sugerencias: archivos grandes no usados recientemente. | Lista ordenada | `find -mtime +N -size +NM` |
| `mac-disk-tree.sh [ruta] [prof]` | Árbol de uso de disco por tamaños. | Árbol | `du -ahx` + `sort -h`, o `ncdu` |
| `mac-duplicates.sh [ruta] [minKB]` | Duplicados por tamaño y hash. Salida: `DUP\|MB\|ruta1\|ruta2\|...`. | Líneas `DUP` | `fdupes` o `rmlint`; mantener el mismo formato de salida |
| `mac-temp-files.sh` | Detecta y limpia `.tmp`, `.swp`, `.DS_Store`, `._*` y cuarentena. | Lista + acciones | `find` con esos patrones; `apt clean` para paquetes |
| `mac-unused-apps.sh` | Apps sin usar según Spotlight (última apertura). | Lista | `find /opt /usr/local -name "*.desktop"` + `atime`/`stat` |
| `mac-disks.sh` | Lista, monta, desmonta y expulsa discos externos. | Estado de volúmenes | `lsblk`, `udisksctl mount/unmount`, `blkid` |

## 3. Rendimiento

| Script | Qué hace | Salida | Equivalente Linux |
|---|---|---|---|
| `mac-free-ram.sh` | Libera memoria sin `sudo`: limpia cachés de usuario y snapshots locales. | Memoria antes/después | `sync; echo 3 > /proc/sys/vm/drop_caches` requiere root; versión sin root: cerrar cachés de usuario, `smem` solo lectura |
| `mac-thermal.sh` | Temperatura y carga (sin `sudo`). | Sensores y carga | `lm-sensors` (`sensors`), `/sys/class/thermal`, `cat /proc/loadavg` |
| `mac-performance-profile.sh` | Perfil ahorro vs máximo y estado de energía. | Estado | `powertop`, `tlp`, `cpupower` |
| `mac-heavy.sh` | Top procesos por memoria: `PID\|MEM%\|NOMBRE`. | 12 líneas | `ps -eo pid=,%mem=,comm= --sort=-%mem \| head` |

## 4. Red

| Script | Qué hace | Salida | Equivalente Linux |
|---|---|---|---|
| `mac-network.sh` | Interfaces, conexiones, puertos, DNS, ping y velocidad (`networkQuality`). | Secciones | `ip a`, `ss -tulpn`, `resolvectl`, `ping`, `speedtest-cli`/`iperf3` |
| `mac-wifi.sh` | Red WiFi actual, RSSI, canal, calidad y contraseñas guardadas. | Secciones | `iw dev`, `nmcli -f ...`, `nmcli dev wifi`; contraseñas en `nmcli -s -g 802-11-wireless-security.psk` |
| `mac-browser-extensions.sh` | Inventario (solo lectura) de extensiones de navegadores. | Lista | Solo aplica si el servidor tiene navegador; normalmente N/A |
| `mac-browser-ext-toggle.sh` | Activa/desactiva extensiones y muestra nombre comercial. | `ESTADO\|nombre\|id` | N/A en servidor sin escritorio |

## 5. Apps y sistema

| Script | Qué hace | Salida | Equivalente Linux |
|---|---|---|---|
| `mac-app-uninstaller.sh <app>` | Desinstala una app y sus restos en `~/Library`, con verificación final. | Log | `apt purge`, `snap remove`, `flatpak uninstall --delete-data` + limpieza de `~/.config` y `~/.local/share` |
| `mac-login-items.sh` | Ítems de inicio con nombres comerciales. | Lista | `systemctl list-unit-files --state=enabled`, `~/.config/autostart/*.desktop` |
| `mac-language-clean.sh [list\|clean]` | Idiomas innecesarios en apps (mantiene es/en/Base). | Lista / acciones | `localepurge` o borrar `*.mo` no usados de `_locales` (solo con dry-run) |
| `mac-battery.sh` | Batería, ciclos y fuente de alimentación. | Secciones | `upower -i`, `/sys/class/power_supply/`; en servidor normalmente N/A |
| `mac-logs.sh` | Visor de logs de MacOptimizer en vivo. | `tail -f` | Mismo script; apunta a `~/MacOptimizer/logs` |

## 6. Limpieza

| Script | Qué hace | Salida | Equivalente Linux |
|---|---|---|---|
| `mac-cache-clean.sh` | Limpia cachés regenerables con lista blanca y log. | Tamaño liberado | `apt clean`, `journalctl --vacuum-time=14d`, `~/.cache` con lista blanca |
| `mac-clean-all.sh` | Limpieza total: cachés + snapshots + RAM + verificación final. | Resumen 4 pasos | Combinar las versiones Linux de caché + `journalctl` + verificación |

## 7. Históricos y datos

| Script | Qué hace | Salida | Equivalente Linux |
|---|---|---|---|
| `mac-export-history.sh` | Exporta históricos de disco y RAM a CSV. | CSV en Escritorio | Mismo script a `~/MacOptimizer/reports/` |
| `mac-export-report.sh` | Informe del equipo a PDF. | PDF | `pandoc`/`enscript`, o Markdown + `wkhtmltopdf` |
| `mac-widget-data.sh` | Datos del widget: `DISK\|nombre\|pct\|libre` y `MEM\|disp\|usada`. | Líneas `DISK`/`MEM` | Mismo formato con `df` y `free` |

## 8. Solo macOS (no se portan)

| Elemento | Motivo |
|---|---|
| `mac-build-pro.sh`, `mac-build-desktop.sh` | Compilan apps SwiftUI para macOS |
| `MacOptimizerPro.app` | Interfaz gráfica nativa macOS |
| `MacOptimizerDesktop.app` | Widget de escritorio con AppKit/Carbon |
| `src/MacOptimizerPro.swift`, `src/MacOptimizerDesktop.swift` | Código Swift de las apps |

En el servidor no hacen falta: el mantenimiento se hace por scripts y systemd.
Si algún día se quiere una interfaz, lo natural en Ubuntu Server es un panel web
ligero (por ejemplo un `index` estático con los reportes) o simplemente `htop`,
`ncdu` y `journalctl`.

## Formato de salida que debe mantenerse

Los agentes de la app gráfica (en el Mac) consumen estos formatos; las versiones
Linux deben mantenerlos idénticos para que la documentación y el widget sigan
siendo compatibles:

- Discos: `DISK|<nombre>|<porcentaje usado>|<libre con sufijo>`
- Memoria: `MEM|<disponible GB>|<usada GB>`
- Procesos pesados: `PID|MEM%|NOMBRE`
- Duplicados: `DUP|<MB>|<ruta1>|<ruta2>|...`
- Extensiones: `ACTIVA\|DESACTIVADA|<nombre comercial>|<id>`
