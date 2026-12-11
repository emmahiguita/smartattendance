# ============================================================================
# ARCHIVO: sync_panel.py
# QUÉ HACE: Expone un panel web visual en tiempo real (`/api/v1/sync/panel`)
#           para monitorear el backend y los datos sincronizados entre celulares.
# CÓMO FUNCIONA: Sirve una vista HTML/CSS/JS estilo clásico 2007 (claro,
#                limpio, alto contraste y tablas nítidas) que consulta cada 3s
#                `/health` y `/api/v1/sync/state`.
# POR QUÉ: Permite verificar visualmente en el PC cuando un celular crea un
#          operario, zona, cuadrilla o horario antes de probar en el segundo.
# ============================================================================
from fastapi import APIRouter
from fastapi.responses import HTMLResponse

router = APIRouter(prefix="/sync", tags=["Sync"])

_PANEL_HTML = """<!DOCTYPE html>
<html lang="es">
<head>
<meta charset="utf-8" />
<meta name="viewport" content="width=device-width,initial-scale=1" />
<title>BuenTiempo · Monitor Backend</title>
<style>
  * { box-sizing:border-box; font-family:"Lucida Grande","Segoe UI",Tahoma,Arial,sans-serif; }
  body { margin:0; background:#E9EDF2; color:#1F2937; padding:20px; }
  .win { max-width:1040px; margin:0 auto; background:#FFFFFF; border:1px solid #B7C0CC; border-radius:6px; box-shadow:0 2px 8px rgba(0,0,0,.08); overflow:hidden; }
  .bar { display:flex; flex-wrap:wrap; justify-content:space-between; align-items:center; gap:10px; padding:12px 18px; background:linear-gradient(#F8FAFC,#DCE3EC); border-bottom:1px solid #B7C0CC; }
  .brand { font-size:17px; font-weight:700; color:#1E3A5F; text-shadow:0 1px 0 #FFF; }
  .pill { display:inline-flex; align-items:center; gap:7px; background:#FFF; border:1px solid #B7C0CC; padding:4px 10px; border-radius:4px; font-size:12px; color:#334155; }
  .dot { width:8px; height:8px; border-radius:50%; background:#16A34A; }
  .btn { background:linear-gradient(#5CA9F8,#2574D8); color:#FFF; border:1px solid #1E5BB8; padding:5px 12px; border-radius:4px; font-size:12px; font-weight:700; cursor:pointer; text-shadow:0 -1px 0 rgba(0,0,0,.25); }
  .btn:hover { filter:brightness(1.05); }
  .body { padding:16px 18px; }
  .grid { display:grid; grid-template-columns:repeat(auto-fit,minmax(150px,1fr)); gap:10px; margin-bottom:16px; }
  .kpi { background:linear-gradient(#FFFFFF,#F3F6FA); border:1px solid #C8D1DC; border-radius:5px; padding:12px; text-align:center; }
  .kpi .v { font-size:24px; font-weight:700; color:#1D4ED8; }
  .kpi .l { font-size:11px; color:#475569; margin-top:3px; text-transform:uppercase; }
  .sec { border:1px solid #C8D1DC; border-radius:5px; margin-bottom:14px; overflow:hidden; background:#FFF; }
  .sec h2 { margin:0; padding:8px 12px; font-size:13px; color:#1E293B; background:linear-gradient(#F7F9FC,#E5EBF2); border-bottom:1px solid #C8D1DC; }
  .sec-in { padding:8px 12px; overflow:auto; }
  table { width:100%; border-collapse:collapse; font-size:12.5px; }
  th, td { text-align:left; padding:7px 9px; border-bottom:1px solid #E2E8F0; }
  th { background:#F8FAFC; color:#334155; font-weight:700; font-size:11.5px; }
  tr:nth-child(even) td { background:#FAFBFD; }
  .empty { color:#64748B; font-size:12.5px; padding:6px 0; }
</style>
</head>
<body>
<div class="win">
  <div class="bar">
    <div class="brand">BuenTiempo · Monitor de Sincronización</div>
    <div style="display:flex;gap:8px;align-items:center">
      <div class="pill"><span class="dot" id="dot"></span><span id="status">Conectando…</span></div>
      <button class="btn" onclick="authorize()">Autorizar</button>
      <button class="btn" onclick="load()">Actualizar</button>
    </div>
  </div>
  <div class="body">
    <div class="grid">
      <div class="kpi"><div class="v" id="kUsers">0</div><div class="l">Cuentas</div></div>
      <div class="kpi"><div class="v" id="kWorkers">0</div><div class="l">Personal / Horarios</div></div>
      <div class="kpi"><div class="v" id="kCrews">0</div><div class="l">Cuadrillas</div></div>
      <div class="kpi"><div class="v" id="kZones">0</div><div class="l">Zonas GPS</div></div>
      <div class="kpi"><div class="v" id="kShifts">0</div><div class="l">Plantillas Turno</div></div>
    </div>
    <div class="sec"><h2>Personal y Horarios Sincronizados</h2><div class="sec-in" id="tWorkers"></div></div>
    <div class="sec"><h2>Cuadrillas y Zonas GPS</h2><div class="sec-in" id="tCrews"></div></div>
    <div class="sec"><h2>Cuentas Registradas (Login)</h2><div class="sec-in" id="tUsers"></div></div>
  </div>
</div>
<script>
let authToken = sessionStorage.getItem('syncAdminToken') || '';
function authorize() {
  const token = prompt('Pega el token de sesión de administrador o supervisor:');
  if (token === null) return;
  authToken = token.trim();
  if (authToken) sessionStorage.setItem('syncAdminToken', authToken);
  else sessionStorage.removeItem('syncAdminToken');
  load();
}
const esc = s => String(s ?? '—').replace(/[&<>]/g, c => ({'&':'&amp;','<':'&lt;','>':'&gt;'}[c]));
function renderTable(id, cols, rows) {
  const el = document.getElementById(id);
  if (!rows || !rows.length) { el.innerHTML = '<div class="empty">Sin datos sincronizados todavía. Crea un usuario u horario en el celular para verlo aquí.</div>'; return; }
  el.innerHTML = '<table><thead><tr>' + cols.map(c => '<th>'+c[1]+'</th>').join('') + '</tr></thead><tbody>'
    + rows.map(r => '<tr>' + cols.map(c => '<td>'+esc(typeof c[0]==='function' ? c[0](r) : r[c[0]])+'</td>').join('') + '</tr>').join('') + '</tbody></table>';
}
async function load() {
  try {
    const [h, s] = await Promise.all([
      fetch('/health').then(r=>r.json()),
      fetch('/api/v1/sync/state', {headers: authToken ? {Authorization: 'Bearer ' + authToken} : {}})
        .then(r=>{ if (!r.ok) throw new Error('Se requiere autorización.'); return r.json(); }),
    ]);
    document.getElementById('status').textContent = 'ONLINE · ' + (h.app || 'API') + ' · ' + new Date().toLocaleTimeString();
    document.getElementById('dot').style.background = '#16A34A';
    document.getElementById('kUsers').textContent = (s.users||[]).length;
    document.getElementById('kWorkers').textContent = (s.workers||[]).length;
    document.getElementById('kCrews').textContent = (s.crews||[]).length;
    document.getElementById('kZones').textContent = (s.work_zones||[]).length;
    document.getElementById('kShifts').textContent = (s.shift_templates||[]).length;
    renderTable('tWorkers', [['document','Cédula'],['name','Nombre'],['job','Rol'],['crew_name','Cuadrilla'],[r=>r.schedule_json?'Asignado':'Sin horario','Horario']], s.workers);
    renderTable('tCrews', [['name','Cuadrilla'],['supervisor_document','CC Supervisor'],['zone_name','Zona GPS'],['valid_from','Desde'],['valid_until','Hasta']], s.crews);
    renderTable('tUsers', [['cedula','Cédula'],[r=>((r.nombre||'')+' '+(r.apellido||'')).trim(),'Nombre'],['cargo','Cargo'],[r=>r.is_admin?'Sí':'No','Admin']], s.users);
  } catch (e) {
    document.getElementById('status').textContent = 'SIN CONEXIÓN';
    document.getElementById('dot').style.background = '#DC2626';
  }
}
load(); setInterval(load, 3000);
</script>
</body>
</html>"""


@router.get("/panel", response_class=HTMLResponse, summary="Monitor visual en vivo")
def sync_monitor_panel() -> HTMLResponse:
    return HTMLResponse(content=_PANEL_HTML)
