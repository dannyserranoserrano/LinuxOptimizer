# LinuxOptimizer

Herramientas de mantenimiento para Linux con **panel gráfico**, widget para el
móvil y tareas programadas. Es el port a Ubuntu del proyecto MacOptimizer,
desarrollado originalmente en macOS.

## Qué incluye

- **29 scripts** de mantenimiento: almacenamiento, memoria, red, Wi-Fi,
  temperatura, procesos, limpieza de cachés, duplicados, integridad, apps,
  discos, logs, exportación de informes y más.
- **Panel web con 33 botones** (`http://127.0.0.1:8767`): cada botón ejecuta su
  herramienta y muestra la salida. Las acciones que modifican piden confirmación.
- **Widget para PhoneBox** en el móvil: barras de espacio por disco, RAM, swap y
  resultado de la última acción.
- **Timers de systemd**: salud diaria, auditoría semanal, limpieza mensual y
  actualización del widget cada 10 minutos.
- **Avisos** en el escritorio del PC y en el móvil al empezar y terminar cada acción.
- **Dashboard HTML** autocontenido (`reports/dashboard.html`).

## Arquitectura

```text
~/LinuxOptimizer/            datos del usuario
├── config/                  plantillas (widget)
├── docs/                    documentación instalada
├── reports/                 auditorías, histórico, dashboard, last-action
├── logs/                    un log por ejecución
├── backups/                 copias antes de mover (nunca se borra)
└── archive/                 archivos apartados

/usr/lib/linuxoptimizer/     programas (paquete .deb)
├── scripts/*.sh
├── web/server.py, index.html
└── config/

~/.config/systemd/user/      timers y servicio web de usuario
```

El panel web es un servidor Python de la biblioteca estándar que ejecuta una
**lista blanca** de comandos (nunca una shell con texto del usuario).

## Instalación

### Paquete .deb (recomendado)

```bash
sudo dpkg -i linuxoptimizer_1.0.0_all.deb
sudo apt -f install          # solo si falta alguna dependencia
linuxoptimizer setup        # como tu usuario, NO con sudo
```

### Configuración

```bash
cp .env.example ~/LinuxOptimizer/.env
```

`.env` (ignorado por git) guarda rutas, puertos, tokens y cualquier dato local.
No subas secretos al repositorio.

### Instalación manual

```bash
mkdir -p ~/LinuxOptimizer/{config,docs,reports,logs,backups,archive,systemd}
cp linux/*.sh ~/LinuxOptimizer/scripts/
cp systemd/* ~/LinuxOptimizer/systemd/
~/LinuxOptimizer/scripts/mac-optimizer-agent.sh status
bash ~/LinuxOptimizer/systemd/instalar-timers.sh
```

## Uso

```bash
linuxoptimizer open                  # abre el panel web en el navegador
linuxoptimizer setup                 # activa panel + timers
linuxoptimizer status                # resumen del sistema
linuxoptimizer audit                 # auditoría y reporte
linuxoptimizer optimize --dry-run     # simulación de limpieza
linuxoptimizer optimize              # limpieza real
linuxoptimizer help                  # todos los comandos
```

Atajos, timers y datos:

```bash
systemctl --user list-timers 'macoptimizer-*'
tail -f ~/LinuxOptimizer/logs/*.log
cat ~/LinuxOptimizer/reports/actions.csv
```

## Comandos principales

| Comando | Qué hace |
|---|---|
| `status` | Sistema, discos, memoria, procesos y timers |
| `audit` | Auditoría de almacenamiento y reporte |
| `optimize [--dry-run]` | Limpieza de cachés regenerables |
| `space-release` | Poda de logs + cachés + resumen de disco |
| `health` | Salud de discos, inodos, SMART y memoria |
| `network`, `wifi`, `thermal`, `performance` | Red, Wi-Fi, temperatura, rendimiento |
| `large`, `suggest`, `tree`, `dups` | Análisis de uso de disco |
| `dups-quarantine`, `temp [--apply]` | Acciones de limpieza con copia |
| `disks`, `login-items`, `unused-apps` | Discos, arranque y apps |
| `integrity`, `export-history`, `export-report` | Integridad y exportación |
| `dashboard`, `widget`, `logs`, `prune` | Panel, widget, logs y retención |

## Seguridad

- Las limpiezas usan **lista blanca** y `--dry-run` antes de actuar.
- Lo que se mueve va a `backups/`; no se borra sin más.
- Las acciones reales del panel piden **confirmación**.
- El panel escucha en `127.0.0.1` por defecto. Para exponerlo en la red, define en
  `.env` `MACOPT_WEB_HOST=0.0.0.0` **y** `MACOPT_WEB_TOKEN=<secreto>`; abre una vez
  `http://<servidor>:8767/?token=<secreto>`. Abre el puerto en el firewall solo en
  redes de confianza.
- La regla `sudoers` opcional se limita a comandos concretos
  (`apt-get clean`, `journalctl --vacuum-time`, `smartctl`, `tee drop_caches`).
  Ver `config/sudoers-linuxoptimizer`.

## Desarrollo y empaquetado

```bash
bash -n linux/*.sh
packaging/build-deb.sh 1.0.0
lintian dist/linuxoptimizer_1.0.0_all.deb
```

## Documentación

| Documento | Contenido |
|---|---|
| `INVENTARIO_HERRAMIENTAS.md` | Herramientas del Mac y su equivalente Linux |
| `GUIA_REPLICACION_UBUNTU.md` | Pasos de replicación |
| `PROTOCOLO_AGENTES_SERVIDOR.md` | Reglas de seguridad y criterios de aceptación |

## Origen

Port de MacOptimizer (macOS) a Ubuntu Server. Las apps SwiftUI del Mac no se
portan; en Linux la interfaz es el panel web.
