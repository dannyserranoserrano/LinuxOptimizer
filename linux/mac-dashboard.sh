#!/usr/bin/env bash
# Genera un panel HTML autocontenido (sin servidor) en reports/dashboard.html.
# Uso: mac-dashboard.sh [--open]
set -uo pipefail
ROOT="${MACOPT_ROOT:-$HOME/LinuxOptimizer}"
REPORTS="$ROOT/reports"
OUT="$REPORTS/dashboard.html"
mkdir -p "$REPORTS"
"$(dirname "$0")/mac-prune.sh" 2>/dev/null || true

esc() { sed 's/&/\&amp;/g; s/</\&lt;/g; s/>/\&gt;/g'; }

disco=$(df -h / | awk 'NR==2{print $3" usados de "$2" · "$4" libres"}')
disco_pct=$(df / | awk 'NR==2{gsub("%","",$5); print $5}')
mem=$(free -h | awk 'NR==2{print $3" usados de "$2}')
mem_pct=$(free | awk 'NR==2{printf "%.0f", $3/$2*100}')
swap=$(free -h | awk 'NR==3{print $3" usados de "$2}')
swap_pct=$(free | awk 'NR==3{printf "%.0f", ($2 ? $3/$2*100 : 0)}')
load=$(cut -d' ' -f1-3 /proc/loadavg)
arriba=$(uptime -p 2>/dev/null || uptime)
timers=$(systemctl --user list-timers 'macoptimizer-*' --no-pager 2>/dev/null | head -8)
proc=$(ps -eo pid=,%mem=,comm= --sort=-%mem 2>/dev/null | head -8 | awk '{printf "%7s  %5s%%  %.26s\n", $1, $2, $3}')
hist=$(tail -5 "$REPORTS/disk-history.csv" 2>/dev/null)
ultimo_audit=$(ls -t "$REPORTS"/audit-* 2>/dev/null | head -1)
audit_txt=$( [ -n "$ultimo_audit" ] && tail -8 "$ultimo_audit" | esc || echo "Sin auditorías todavía.")

cat > "$OUT" <<HTML
<!doctype html>
<html lang="es">
<head>
<meta charset="utf-8">
<meta http-equiv="refresh" content="60">
<meta name="viewport" content="width=device-width, initial-scale=1">
<title>LinuxOptimizer · $(hostname)</title>
<style>
  :root { --bg:#0b1220; --card:#0f172a; --line:#1e293b; --tx:#e5e7eb; --mut:#94a3b8; --ac:#2dd4bf; --pu:#a78bfa; --pk:#f472b6; }
  * { box-sizing:border-box; }
  body { margin:0; padding:24px; background:var(--bg); color:var(--tx); font-family:system-ui,-apple-system,sans-serif; }
  h1 { font-size:22px; margin:0 0 18px; } h1 small { color:var(--mut); font-weight:400; font-size:14px; }
  h2 { font-size:13px; letter-spacing:.12em; text-transform:uppercase; color:var(--mut); margin:0 0 10px; }
  .grid { display:grid; grid-template-columns:repeat(auto-fit,minmax(240px,1fr)); gap:14px; margin-bottom:18px; }
  .card { background:var(--card); border:1px solid var(--line); border-radius:14px; padding:16px; }
  .big { font-size:34px; font-weight:700; color:var(--ac); line-height:1.1; }
  .card p { color:var(--mut); font-size:13px; margin:8px 0 0; }
  .bar { height:8px; background:#1e293b; border-radius:6px; overflow:hidden; margin-top:10px; }
  .bar i { display:block; height:100%; background:var(--ac); }
  .bar.mem i { background:var(--pu); } .bar.swap i { background:var(--pk); }
  pre { background:var(--card); border:1px solid var(--line); border-radius:12px; padding:14px; overflow:auto; font-size:12.5px; color:#cbd5e1; }
  .row { display:grid; grid-template-columns:1fr 1fr; gap:14px; }
  .row > div { min-width:0; }
  @media (max-width:700px) { .row { grid-template-columns:1fr; } }
</style>
</head>
<body>
<h1>LinuxOptimizer <small>$(hostname) · $(date '+%F %T') · se actualiza solo cada 60 s</small></h1>

<div class="grid">
  <div class="card"><h2>Disco /</h2><div class="big">${disco_pct}%</div><div class="bar"><i style="width:${disco_pct}%"></i></div><p>${disco}</p></div>
  <div class="card"><h2>RAM</h2><div class="big">${mem_pct}%</div><div class="bar mem"><i style="width:${mem_pct}%"></i></div><p>${mem}</p></div>
  <div class="card"><h2>Swap</h2><div class="big">${swap_pct}%</div><div class="bar swap"><i style="width:${swap_pct}%"></i></div><p>${swap}</p></div>
  <div class="card"><h2>Carga</h2><div class="big">${load}</div><p>${arriba}</p></div>
</div>

<div class="row">
  <div><h2>Timers LinuxOptimizer</h2><pre>${timers}</pre></div>
  <div><h2>Top RAM</h2><pre>${proc}</pre></div>
</div>

<div class="row">
  <div><h2>Histórico de disco (últimas muestras)</h2><pre>${hist}</pre></div>
  <div><h2>Última auditoría</h2><pre>${audit_txt}</pre></div>
</div>
</body>
</html>
HTML

echo "Panel: $OUT"
if [ "${1:-}" = "--open" ]; then
  xdg-open "$OUT" >/dev/null 2>&1 &
fi
