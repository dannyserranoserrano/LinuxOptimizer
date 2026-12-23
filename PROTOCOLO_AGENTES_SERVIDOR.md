# Protocolo para los agentes del servidor

Este documento es normativo: los agentes que repliquen MacOptimizer en el
servidor deben seguirlo en orden.

## 1. Antes de tocar nada

1. Leer `README.md`, este protocolo y `INVENTARIO_HERRAMIENTAS.md`.
2. Comprobar el entorno: `uname -a`, `bash --version`, `systemctl --version`.
3. Verificar que existe `~/MacOptimizer` con `scripts/ config/ docs/ reports/ logs/ backups/ archive/`. Si no existe, crearlo (sección 1 de la guía).
4. Nunca asumir que un script macOS funciona tal cual: revisar la tabla de adaptación.

## 2. Orden de trabajo obligatorio

```text
1. Copiar scripts Linux a ~/MacOptimizer/scripts/
2. bash -n de cada script           (sintaxis)
3. Ejecutar en modo lectura:        status, audit
4. Ejecutar en seco:                optimize --dry-run
5. Revisar el log y el reporte
6. Solo entonces:                  optimize real
7. Instalar los systemd timers
8. Verificar con list-timers
```

Nunca saltarse los pasos 3-5.

## 3. Reglas de seguridad

- **Nunca** borrar fuera de la lista blanca del script de limpieza.
- Antes de borrar: mover a `~/MacOptimizer/backups/` si ocupa más de 10 MB.
- **No** tocar `/etc`, `/boot`, `/var/lib`, unidades montadas ni bases de datos de servicios.
- **No** usar `sudo` salvo para `apt-get clean` y `journalctl --vacuum-*`.
- Si un comando puede afectar a un servicio en marcha, primero `systemctl status <servicio>`.
- Los scripts deben ser **idempotentes**: ejecutarlos dos veces no debe romper nada.
- Todo debe quedar registrado en `~/MacOptimizer/logs/` con fecha.

## 4. Formato de salida que no se puede cambiar

La app del Mac y el widget consumen estos formatos; las versiones Linux deben
respetarlos:

```text
DISK|<nombre>|<porcentaje usado>|<libre>
MEM|<disponible GB>|<usada GB>
PID|MEM%|NOMBRE
DUP|<MB>|<ruta1>|<ruta2>|...
ACTIVA|<nombre comercial>|<id>
```

## 5. Formato del reporte final de cada agente

Al terminar, escribir en `reports/<fecha>-replicacion.md`:

```markdown
# Replicación MacOptimizer en Ubuntu Server

- Fecha: AAAA-MM-DD HH:MM
- Host: <hostname> (<uname -a>)
- Scripts portados: N
- Timers activos: audit, health, monthly
- Pruebas: status OK / audit OK / dry-run OK
- Pendientes:
  - ...
- Riesgos detectados:
  - ...
```

Y mostrarlo también por terminal (resumen de 5-10 líneas).

## 6. Criterios de aceptación

La replicación se considera terminada cuando:

- [ ] `~/MacOptimizer` existe con la estructura acordada.
- [ ] `bash -n` pasa en todos los scripts.
- [ ] `mac-optimizer-agent.sh status` responde sin errores.
- [ ] `mac-optimizer-agent.sh audit` genera un reporte.
- [ ] `mac-optimizer-agent.sh optimize --dry-run` no modifica nada.
- [ ] Los tres timers (`audit`, `health`, `monthly`) están `enabled` y aparecen en `list-timers`.
- [ ] Hay un log por ejecución en `logs/`.
- [ ] El reporte final está en `reports/`.

## 7. Qué NO replicar

- Las apps SwiftUI (`MacOptimizerPro.app`, `MacOptimizerDesktop.app`) y sus fuentes.
- Scripts de compilación Swift (`mac-build-pro.sh`, `mac-build-desktop.sh`).
- Todo lo específico de iCloud, launchd, `pmset`, `system_profiler`, `security` y `osascript`.

## 8. Comunicación

Si algo falla: no improvisar con `sudo` ni borrados. Detenerse, registrar el
error en el reporte y pedir decisión humana.
