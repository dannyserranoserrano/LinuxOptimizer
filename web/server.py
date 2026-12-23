#!/usr/bin/env python3
"""Panel web de LinuxOptimizer.

Sirve la interfaz con un botón por herramienta y ejecuta SOLO los comandos de
la lista blanca de abajo. Nunca abre una shell con texto del usuario.

Variables de entorno:
  MACOPT_WEB_HOST   interfaz de escucha (127.0.0.1 por defecto)
  MACOPT_WEB_PORT   puerto (8767 por defecto)
  MACOPT_WEB_TOKEN  si se define, exige la cabecera X-MacOpt-Token
  MACOPT_ROOT       raíz de LinuxOptimizer (~/LinuxOptimizer por defecto)
"""
import hmac
import json
import os
import subprocess
import threading
import time
from http.server import BaseHTTPRequestHandler, ThreadingHTTPServer
from pathlib import Path
from urllib.parse import parse_qs, urlparse

MAX_BODY = 1_000_000  # 1 MB: el panel solo manda {"confirm":true}

ROOT = Path(os.environ.get("MACOPT_ROOT", Path.home() / "LinuxOptimizer"))
SCRIPTS = ROOT / "scripts"
AGENT = str(SCRIPTS / "mac-optimizer-agent.sh")
WEB = Path(__file__).resolve().parent
HOST = os.environ.get("MACOPT_WEB_HOST", "127.0.0.1")
PORT = int(os.environ.get("MACOPT_WEB_PORT", "8767"))
TOKEN = os.environ.get("MACOPT_WEB_TOKEN", "")
LOCK = threading.Lock()
MAX_OUTPUT = 200_000


def cmd(cid, group, label, desc, argv, icon="•", risk="safe", timeout=300):
    return {"id": cid, "group": group, "label": label, "desc": desc,
            "argv": argv, "icon": icon, "risk": risk, "timeout": timeout}


COMMANDS = [
    # Estado
    cmd("status", "Estado", "Estado del sistema",
        "Sistema, discos, memoria, top de procesos y timers.", [AGENT, "status"], "🖥️", timeout=120),
    cmd("audit", "Estado", "Auditoría completa",
        "Revisa almacenamiento y genera un reporte en reports/.", [AGENT, "audit"], "🔎", timeout=900),
    cmd("dashboard", "Estado", "Regenerar panel HTML",
        "Actualiza reports/dashboard.html con los datos de ahora.", [AGENT, "dashboard"], "📊", timeout=120),
    cmd("timers", "Estado", "Timers programados",
        "Tareas automáticas activas y su próxima ejecución.",
        ["systemctl", "--user", "list-timers", "macoptimizer-*", "--no-pager"], "⏱️", timeout=30),
    # Almacenamiento
    cmd("health", "Almacenamiento", "Salud de almacenamiento",
        "Discos, volúmenes, inodos, SMART (si hay root) y memoria.", [AGENT, "health"], "💽", timeout=600),
    cmd("large", "Almacenamiento", "Archivos grandes (>500M)",
        "Solo informa; no mueve ni borra nada.", [AGENT, "large", "500M"], "🐘", timeout=900),
    cmd("suggest", "Almacenamiento", "Sugerencias de limpieza",
        "Ficheros de más de 100 MB sin usar desde hace 180 días.", [AGENT, "suggest", "180", "100"], "💡", timeout=900),
    cmd("tree", "Almacenamiento", "Árbol de uso de HOME",
        "Qué carpetas ocupan más (profundidad 2).", [AGENT, "tree", str(Path.home()), "2"], "🌳", timeout=600),
    cmd("dups", "Almacenamiento", "Duplicados en HOME",
        "Agrupa por tamaño y hash (puede tardar).", [AGENT, "dups", str(Path.home()), "1024"], "🧬", timeout=1800),
    cmd("disks", "Almacenamiento", "Discos y volúmenes",
        "Estado de bloques y montajes.", [AGENT, "disks", "status"], "🗄️", timeout=120),
    cmd("integrity", "Almacenamiento", "Verificar integridad",
        "Comprueba el manifiesto sha256 si existe.", [AGENT, "integrity"], "🧾", timeout=900),
    cmd("export-history", "Almacenamiento", "Exportar histórico",
        "CSV fechado con el histórico de disco.", [AGENT, "export-history"], "📤", timeout=120),
    cmd("export-report", "Almacenamiento", "Exportar informe",
        "Informe Markdown (PDF si hubiera pandoc).", [AGENT, "export-report"], "📄", timeout=300),
    # Red y hardware
    cmd("network", "Red y hardware", "Red e interfaces",
        "Interfaces, puertos, DNS, ping y velocidad.", [AGENT, "network"], "🌐", timeout=180),
    cmd("wifi", "Red y hardware", "Wi-Fi",
        "Red actual, redes visibles y conexiones guardadas.", [AGENT, "wifi"], "📶", timeout=120),
    cmd("thermal", "Red y hardware", "Temperatura y CPU",
        "Sensores, carga y procesos que más CPU usan.", [AGENT, "thermal"], "🌡️", timeout=120),
    cmd("performance", "Red y hardware", "Perfil de rendimiento",
        "Gobernador de CPU, frecuencias y perfil de energía.", [AGENT, "performance"], "⚡", timeout=120),
    cmd("login-items", "Red y hardware", "Arranque automático",
        "Servicios habilitados y entradas autostart.", [AGENT, "login-items"], "🚀", timeout=120),
    cmd("free-ram", "Red y hardware", "Memoria y swap",
        "Informe de memoria, swap por proceso y top de RAM.", [AGENT, "free-ram"], "🧠", timeout=120),
    # Limpieza
    cmd("optimize-dry", "Limpieza", "Optimizar (simulación)",
        "Muestra qué cachés limpiaría, sin tocar nada.", [AGENT, "optimize", "--dry-run"], "🧪", timeout=600),
    cmd("optimize", "Limpieza", "Optimizar (real)",
        "Limpia cachés regenerables de la lista blanca.", [AGENT, "optimize"], "🧹", risk="action", timeout=900),
    cmd("temp-dry", "Limpieza", "Temporales (simulación)",
        "Lista temporales huérfanos de HOME.", [AGENT, "temp"], "🗑️", timeout=600),
    cmd("temp-apply", "Limpieza", "Temporales a cuarentena",
        "Mueve los temporales a backups/ (no borra).", [AGENT, "temp", "--apply"], "📦", risk="action", timeout=600),
    cmd("clean-all", "Limpieza", "Limpieza total ahora",
        "Cachés + verificación de salud, como el timer mensual.", [AGENT, "monthly"], "🧼", risk="action", timeout=1800),
    cmd("dups-quarantine", "Limpieza", "Cuarentena de duplicados",
        "Mueve los duplicados de HOME a backups/ (conserva uno de cada grupo).",
        [AGENT, "dups-quarantine", str(Path.home()), "1024"], "🧬", risk="action", timeout=1800),
    cmd("prune", "Limpieza", "Purgar logs antiguos",
        "Borra logs de +90 días y reportes de +180; recorta el histórico.",
        [AGENT, "prune"], "🗃️", risk="action", timeout=120),
    # Apps y sistema
    cmd("unused-apps", "Apps y sistema", "Apps de escritorio",
        "Apps instaladas y días desde su último uso.", [AGENT, "unused-apps"], "📱", timeout=180),
    cmd("language", "Apps y sistema", "Idiomas instalados",
        "Locales y espacio por idioma (solo informa).", [AGENT, "language"], "🗣️", timeout=180),
    cmd("logs", "Apps y sistema", "Logs de LinuxOptimizer",
        "Lista los últimos logs generados.", [AGENT, "logs", "list"], "📜", timeout=60),
    # Panel PhoneBox
    cmd("widget-push", "Panel PhoneBox", "Actualizar widget",
        "Publica disco, RAM y swap en el panel del móvil.", [AGENT, "widget"], "📲", timeout=60),
    cmd("widget-page", "Panel PhoneBox", "Ir a la página del widget",
        "Cambia el panel a la página LinuxOptimizer.",
        ["curl", "-s", "-X", "POST", "http://127.0.0.1:8765/api/goto/macopt"], "🧰", timeout=30),
    cmd("widget-push-data", "Panel PhoneBox", "Enviar datos al widget",
        "Empuja los valores actuales al panel (push).", [str(SCRIPTS / "macopt-widget-push.sh")], "📡", timeout=60),
    cmd("phonebox-restart", "Panel PhoneBox", "Reiniciar panel PhoneBox",
        "Reinicia el agente del panel; se reconecta en unos segundos.",
        ["systemctl", "--user", "restart", "phonebox.service"], "🔄", risk="action", timeout=60),
]
BY_ID = {c["id"]: c for c in COMMANDS}
PUBLIC = [{k: v for k, v in c.items() if k != "argv"} for c in COMMANDS]


def sh(argv, timeout=10):
    try:
        p = subprocess.run(argv, capture_output=True, text=True, errors="replace", timeout=timeout)
        return p.stdout.strip()
    except Exception:
        return ""


def state():
    disk = mem = None
    for line in sh([AGENT, "widget"], timeout=20).splitlines():
        p = line.split("|")
        if p[0] == "DISK" and len(p) >= 4:
            disk = {"name": p[1], "pct": p[2], "free": p[3]}
        elif p[0] == "MEM" and len(p) >= 3:
            mem = {"avail": p[1], "used": p[2]}
    swap = {"total": 0, "used": 0}
    fr = sh(["free", "-m"]).splitlines()
    if len(fr) > 2:
        f = fr[2].split()
        swap = {"total": int(f[1]), "used": int(f[2])}
    timers = [l for l in sh(["systemctl", "--user", "list-timers", "macoptimizer-*", "--no-pager"]).splitlines() if l.strip()][:6]
    return {"host": os.uname().nodename, "time": time.strftime("%F %T"),
            "disk": disk, "mem": mem, "swap": swap, "timers": timers}


class Handler(BaseHTTPRequestHandler):
    server_version = "LinuxOptimizer/1.0"

    def _send(self, code, body, ctype="application/json; charset=utf-8"):
        data = body if isinstance(body, bytes) else body.encode()
        self.send_response(code)
        self.send_header("Content-Type", ctype)
        self.send_header("Content-Length", str(len(data)))
        self.send_header("Cache-Control", "no-store")
        self.send_header("X-Content-Type-Options", "nosniff")
        self.send_header("X-Frame-Options", "DENY")
        self.send_header("Referrer-Policy", "no-referrer")
        self.end_headers()
        self.wfile.write(data)

    def _auth_ok(self):
        # En localhost no hace falta token: quien entra ya es el propio usuario.
        if self.client_address[0] in ("127.0.0.1", "::1"):
            return True
        if not TOKEN:
            return True
        given = self.headers.get("X-MacOpt-Token") or \
            (parse_qs(urlparse(self.path).query).get("token") or [""])[0]
        return hmac.compare_digest(given, TOKEN)

    def _same_origin(self):
        origin = self.headers.get("Origin")
        host = self.headers.get("Host")
        if not origin or not host:
            return True
        return urlparse(origin).netloc == host

    def do_GET(self):
        path = self.path.split("?")[0]
        # La página en sí no lleva secretos; los datos y las acciones sí piden token.
        if path in ("/", "/index.html"):
            return self._send(200, (WEB / "index.html").read_bytes(), "text/html; charset=utf-8")
        if path == "/favicon.ico":
            return self._send(204, b"")
        if not self._auth_ok():
            return self._send(401, json.dumps({"error": "token requerido"}))
        if path == "/api/commands":
            return self._send(200, json.dumps({"commands": PUBLIC}))
        if path == "/api/state":
            return self._send(200, json.dumps(state()))
        if path == "/dashboard.html":
            f = ROOT / "reports" / "dashboard.html"
            if f.exists():
                return self._send(200, f.read_bytes(), "text/html; charset=utf-8")
            return self._send(404, json.dumps({"error": "genera antes el panel con el botón «Regenerar panel HTML»"}))
        return self._send(404, json.dumps({"error": "no encontrado"}))

    def do_POST(self):
        path = self.path.split("?")[0]
        if not self._auth_ok():
            return self._send(401, json.dumps({"error": "token requerido"}))
        if not path.startswith("/api/run/"):
            return self._send(404, json.dumps({"error": "no encontrado"}))
        c = BY_ID.get(path[len("/api/run/"):])
        if not c:
            return self._send(404, json.dumps({"error": "comando desconocido"}))
        # Anti-CSRF: solo JSON del mismo origen (un formulario web no puede poner este Content-Type)
        ctype = (self.headers.get("Content-Type") or "").split(";")[0].strip().lower()
        if ctype != "application/json":
            return self._send(415, json.dumps({"error": "Content-Type debe ser application/json"}))
        if not self._same_origin():
            return self._send(403, json.dumps({"error": "origen no permitido"}))
        length = int(self.headers.get("Content-Length") or 0)
        if length > MAX_BODY:
            return self._send(413, json.dumps({"error": "cuerpo demasiado grande"}))
        raw = self.rfile.read(length) if length else b"{}"
        try:
            payload = json.loads(raw or b"{}")
        except json.JSONDecodeError:
            payload = {}
        if c["risk"] == "action" and not payload.get("confirm"):
            return self._send(400, json.dumps({"error": "esta acción necesita confirmación"}))
        if not LOCK.acquire(blocking=False):
            return self._send(409, json.dumps({"error": "ya hay una tarea en marcha; espera a que termine"}))
        try:
            t0 = time.time()
            env = os.environ.copy()
            env["PATH"] = str(Path.home() / ".local/bin") + ":" + env.get("PATH", "/usr/bin:/bin")
            try:
                p = subprocess.run(c["argv"], capture_output=True, text=True, errors="replace",
                                   timeout=c["timeout"], env=env, cwd=str(ROOT))
                output = (p.stdout or "") + (p.stderr or "")
                code = p.returncode
            except subprocess.TimeoutExpired as e:
                output = ((e.stdout or "") if isinstance(e.stdout, str) else "") + \
                         ((e.stderr or "") if isinstance(e.stderr, str) else "") + "\n[tiempo máximo agotado]"
                code = 124
            except Exception as e:  # noqa: BLE001 - se devuelve al usuario como texto
                output, code = f"Error: {e}", 1
            return self._send(200, json.dumps({"id": c["id"], "code": code,
                                               "seconds": round(time.time() - t0, 1),
                                               "output": output[-MAX_OUTPUT:]}))
        finally:
            LOCK.release()

    def log_message(self, fmt, *args):
        print(f"{self.address_string()} - {fmt % args}", flush=True)


def main():
    srv = ThreadingHTTPServer((HOST, PORT), Handler)
    print(f"LinuxOptimizer web en http://{HOST}:{PORT}  (root: {ROOT})", flush=True)
    try:
        srv.serve_forever()
    except KeyboardInterrupt:
        pass


if __name__ == "__main__":
    main()
