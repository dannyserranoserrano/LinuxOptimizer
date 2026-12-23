# Guía de replicación en Ubuntu Server

Objetivo: que tu servidor Ubuntu tenga el mismo mantenimiento que el Mac,
adaptado a Linux, en `~/LinuxOptimizer/`.

## 0. Requisitos

```bash
sudo apt update
sudo apt install -y bash coreutils findutils gawk sed grep util-linux \
  procps psmisc lm-sensors smartmontools nvme-cli hdparm fdupes jq \
  rsync cron
# opcionales: ncdu, iotop, iftop, speedtest-cli, needrestart
```

Comprobar versiones:

```bash
bash --version | head -1
systemctl --version | head -1
```

## 1. Estructura de directorios

Debe ser idéntica a la del Mac para que los agentes no se pierdan:

```text
~/MacOptimizer/
├── scripts/     # scripts .sh (portados)
├── config/      # configuración (tema, discos, manifiestos)
├── docs/        # esta documentación
├── reports/     # históricos CSV y auditorías
├── logs/        # un log por ejecución
├── backups/     # copias antes de borrar o mover
└── archive/     # archivos grandes movidos fuera del disco principal
```

```bash
mkdir -p ~/MacOptimizer/{scripts,config,docs,reports,logs,backups,archive}
```

## 2. Instalación de los scripts

1. Copiar los scripts Linux de `linux/` a `~/MacOptimizer/scripts/`.
2. Dar permisos:

```bash
chmod +x ~/MacOptimizer/scripts/*.sh
bash -n ~/MacOptimizer/scripts/*.sh   # verificación de sintaxis
```

3. Probar siempre primero en seco:

```bash
~/MacOptimizer/scripts/mac-optimizer-agent.sh status
~/MacOptimizer/scripts/mac-optimizer-agent.sh audit
~/MacOptimizer/scripts/mac-optimizer-agent.sh optimize --dry-run
```

## 3. Tabla de adaptación macOS → Linux

| Concepto macOS | Uso en MacOptimizer | En Ubuntu Server |
|---|---|---|
| `vm_stat`, `sysctl vm.swapusage` | RAM | `free -b`, `/proc/meminfo`, `swapon --show` |
| `df -H` | Discos | Igual (`df -H`) |
| `diskutil` | Gestor de discos | `lsblk`, `blkid`, `udisksctl` |
| `du -k`, `find` | Archivos grandes y duplicados | Igual |
| `tzutil thinlocalsnapshots` | Snapshots | `journalctl --vacuum-size=`, snapshots de LVM/btrfs con `lvremove`/`btrfs subvolume delete` (solo con confirmación) |
| `purge` / memoria | Liberar RAM | `sync && echo 3 > /proc/sys/vm/drop_caches` (solo root, usar con cuidado); sin root: cerrar procesos y cachés de usuario |
| `pmset`, `powermetrics` | Energía y batería | `powertop`, `tlp`, `cpupower` |
| `system_profiler SPHardwareDataType` | Hardware | `lscpu`, `sudo dmidecode`, `lspci`, `lsblk` |
| `system_profiler SPAirPortDataType` | WiFi | `iw dev`, `nmcli`, `ip -br link`, `rfkill` |
| `security find-generic-password` | Contraseñas WiFi | `nmcli -s -g 802-11-wireless-security.psk connection show "<SSID>"` (pide sudo) |
| `osascript display notification` | Avisos | `notify-send` (si hay escritorio) o `logger` |
| `open` | Abrir carpetas/apps | `xdg-open` |
| `launchctl`, `launchd` | Tareas programadas | `systemd` (servicios + timers) o `cron` |
| `security`, `codesign`, `swiftc` | Apps GUI | No aplica |

## 4. Programación: launchd → systemd

En el Mac hay 4 LaunchAgents:

| LaunchAgent | Frecuencia |
|---|---|
| `com.example.macoptimizer.health` | Diaria |
| `com.example.macoptimizer.audit` | Semanal |
| `com.example.macoptimizer.monthly` | Día 1 de cada mes, 10:00 |
| `com.example.macoptimizer.desktop` | Widget al iniciar sesión (solo macOS) |

En Ubuntu se sustituyen por timers. Plantillas listas en `systemd/`:

```text
systemd/macoptimizer-health.service
systemd/macoptimizer-health.timer
systemd/macoptimizer-audit.service
systemd/macoptimizer-audit.timer
systemd/macoptimizer-monthly.service
systemd/macoptimizer-monthly.timer
```

Instalación (timers de usuario, sin sudo):

```bash
mkdir -p ~/.config/systemd/user
cp ~/MacOptimizer/docs/linux-replication/systemd/* ~/.config/systemd/user/
systemctl --user daemon-reload
systemctl --user enable --now macoptimizer-health.timer
systemctl --user enable --now macoptimizer-audit.timer
systemctl --user enable --now macoptimizer-monthly.timer
systemctl --user list-timers 'macoptimizer-*'
```

Para que los timers de usuario sigan activos sin sesión abierta:

```bash
sudo loginctl enable-linger "$USER"
```

Alternativa con cron (`crontab -e`):

```cron
0 8 * * *   ~/MacOptimizer/scripts/mac-optimizer-agent.sh health  >/dev/null 2>&1
0 9 * * 1   ~/MacOptimizer/scripts/mac-optimizer-agent.sh audit   >/dev/null 2>&1
0 10 1 * *  ~/MacOptimizer/scripts/mac-optimizer-agent.sh monthly >/dev/null 2>&1
```

## 5. Adaptaciones por script

### 5.1 Agente (`mac-optimizer-agent.sh`)

- Sustituir `vm_stat`/`sysctl` por `free -m` y `swapon --show`.
- Sustituir `system_profiler` por `lscpu` y `lsblk -o NAME,SIZE,FSTYPE,MOUNTPOINTS`.
- La comprobación de permisos debe mirar `~/MacOptimizer`, el archivo externo
  montado (si lo hay) y no iCloud (no existe en Linux).
- Mantener los comandos `status`, `audit`, `report`, `optimize [--dry-run]`, `perms`.

### 5.2 Limpieza (`mac-cache-clean.sh`)

Lista blanca obligatoria; nunca borrar fuera de ella:

```bash
~/.cache/thumbnails/*      ~/.cache/pip/*          ~/.npm/_cacache/*
~/.cache/yarn/*           ~/.cache/go-build/*     ~/.cache/mozilla/*
/var/tmp/* (más de 7 días)
# con sudo:
apt-get clean             journalctl --vacuum-time=14d
```

Siempre: tamaño antes/después, log en `logs/` y `--dry-run`.

### 5.3 Salud (`mac-storage-health.sh`)

```bash
df -H / | awk 'NR==2{print $5, $4}'
lsblk -o NAME,SIZE,FSTYPE,MOUNTPOINTS
find "$HOME" -xtype l 2>/dev/null | head     # symlinks rotos
# histórico:
echo "$(date +%F),$(df / | awk 'NR==2{gsub("%","");print 100-$5}')" >> ~/MacOptimizer/reports/disk-history.csv
```

### 5.4 Red (`mac-network.sh`, `mac-wifi.sh`)

```bash
ip -br address; ss -tulpn; resolvectl status | head -20
ping -c 4 1.1.1.1
iw dev 2>/dev/null; nmcli -t -f ACTIVE,SSID,SIGNAL dev wifi 2>/dev/null | head
# velocidad:
command -v speedtest-cli >/dev/null && speedtest-cli --simple || echo "speedtest no instalado"
```

### 5.5 Duplicados (`mac-duplicates.sh`)

Mantener el formato `DUP|MB|ruta1|ruta2|...` usando `fdupes`:

```bash
fdupes -r -S "$HOME" 2>/dev/null | awk '...'   # agrupar por bloque
```

### 5.6 Widget y app gráfica

No se portan. En el servidor el equivalente es:

```bash
htop          # procesos y RAM
ncdu ~        # disco interactivo
journalctl -u macoptimizer-audit.service -f   # logs
```

## 6. Verificación final

```bash
~/MacOptimizer/scripts/mac-optimizer-agent.sh status
~/MacOptimizer/scripts/mac-optimizer-agent.sh audit
~/MacOptimizer/scripts/mac-optimizer-agent.sh optimize --dry-run
systemctl --user list-timers 'macoptimizer-*'
tail -20 ~/MacOptimizer/logs/*.log
```

Criterio: todas las secciones responden, el dry-run no modifica nada y los
timers aparecen con próxima ejecución.

## 7. Límites y seguridad

- No usar `sudo` salvo para `apt clean` y `journalctl --vacuum-*`.
- Nunca `rm -rf` fuera de la lista blanca; mover a `backups/` antes de borrar.
- No tocar `/etc`, `/boot`, `/var/lib` ni discos montados sin confirmación.
- En un servidor, un “optimizar” que rompa un servicio es peor que un disco
  lleno: ante la duda, solo informar.
