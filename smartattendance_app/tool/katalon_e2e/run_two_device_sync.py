# ============================================================================
# ARCHIVO: run_two_device_sync.py
# QUÉ HACE: Prueba E2E simultánea en 2 celulares reales sincronizados por PC:
#           - Samsung (Admin -> Supervisor -> crea Operario + Turno Mañana)
#           - OPPO (Operario inicia sesión desde la nube local listo para marcar)
# CÓMO FUNCIONA: Activa `adb reverse tcp:8000 tcp:8000` en ambos teléfonos,
#                graba 2 MP4 simultáneos con scrcpy y verifica `/sync/state`.
# POR QUÉ: Demuestra sincronización real multi-dispositivo de extremo a extremo.
# ============================================================================

import json
import sys
import time
import urllib.request
from pathlib import Path

from katalon_driver import KatalonDriver
from run_roles_suite import login_as, logout_current

SAMSUNG = sys.argv[1] if len(sys.argv) > 1 else "192.168.0.12:5555"
OPPO = sys.argv[2] if len(sys.argv) > 2 else "VGL7MVFMDYQG8T55"
OUT_DIR = Path(r"D:\BuenTiempo_APK\evidencias")
VID_SAM = OUT_DIR / "sync_samsung_supervisor.mp4"
VID_OPPO = OUT_DIR / "sync_oppo_operario.mp4"


def prep_login_screen(d: KatalonDriver) -> None:
    d.adb("reverse", "tcp:8000", "tcp:8000")
    d.shell("am force-stop io.smartattendance.attendance && sleep 1 && am start -n io.smartattendance.attendance/.MainActivity && sleep 4")
    d.dismiss_kb()
    d.find_node(r"Iniciar sesión|Ingresar como|Perfil|Equipos", timeout=12.0)
    if not d.find_node(r"Iniciar sesión|Ingresar como", timeout=3.0):
        logout_current(d)
    d.dismiss_kb()
    d.assert_visible(r"Iniciar sesión|Ingresar como")


def wait_backend_has_worker(doc: str, timeout: float = 15.0) -> bool:
    end = time.time() + timeout
    while time.time() < end:
        try:
            with urllib.request.urlopen("http://127.0.0.1:8000/api/v1/sync/state", timeout=3) as r:
                data = json.loads(r.read().decode("utf-8"))
                if any(w.get("document") == doc for w in data.get("workers", [])):
                    return True
        except Exception:
            pass
        time.sleep(1.0)
    return False


def main() -> int:
    sam = KatalonDriver(SAMSUNG)
    opp = KatalonDriver(OPPO)
    sfx = str(int(time.time()))[-4:]
    sup_name, sup_cc, sup_pw = f"Sup_Sync_{sfx}", f"104500{sfx}", "Sup2026*"
    crew_name = f"Cuadrilla_Sync_{sfx}"
    op_name, op_cc, op_pw = f"Op_Sync_{sfx}", f"107800{sfx}", "Oper2026*"

    print("[PREP] Preparando Samsung y OPPO en pantalla de Login...", flush=True)
    prep_login_screen(sam)
    prep_login_screen(opp)

    sam.start_recording(VID_SAM, max_seconds=300)
    opp.start_recording(VID_OPPO, max_seconds=300)
    t0 = time.time()
    try:
        print(f"[SAMSUNG · FASE 1] Super Admin crea {sup_name} ({sup_cc}) y {crew_name}", flush=True)
        login_as(sam, "1007331963", "Admin2026*", admin_tab=True)
        if sam.find_node(r"Mientras la app", timeout=2.5):
            sam.tap_text(r"Mientras la app", fallback=(540, 1940), wait=0.8)
        sam.tap_text(r"Equipos", fallback=(427, 2177), wait=0.8)
        sam.assert_visible(r"SITIOS DE TRABAJO")
        sam.tap_text(r"Personal", fallback=(418, 328), wait=0.8)
        sam.assert_visible(r"DIRECTORIO DE PERSONAL")
        sam.tap_text(r"^Nuevo$", fallback=(910, 685), wait=1.0)
        sam.assert_visible(r"DATOS PERSONALES Y ACCESO")
        sam.type_edittext_batch([(0, sup_name), (1, sup_cc), (2, sup_pw), (3, sup_pw)])
        sam.dismiss_kb()
        sam.tap_text(r"Rol / Nivel de acceso", fallback=(540, 675), wait=0.7)
        sam.tap_text(r"Supervisor", fallback=(540, 2090), wait=0.5)
        sam.tap_text(r"^Guardar$", fallback=(950, 180), wait=1.5)
        sam.assert_visible(sup_name)

        sam.tap_text(r"^Equipos$", fallback=(176, 328), wait=0.8)
        sam.tap_text(r"\+ Nuevo Equipo", fallback=(792, 498), wait=1.0)
        sam.type_edittext(0, crew_name, clear=False)
        sam.dismiss_kb()
        sam.tap_text(r"^Elegir$", fallback=(980, 636), wait=0.8)
        sam.tap_text_scroll(sup_cc, wait=0.5)
        sam.tap_text(r"Guardar", fallback=(957, 185), wait=1.5)
        sam.assert_visible_scroll(crew_name)
        print("[PASS] Samsung Fase 1 completada", flush=True)
        logout_current(sam)

        print(f"[SAMSUNG · FASE 2] Supervisor {sup_name} crea Operario {op_name} ({op_cc})", flush=True)
        login_as(sam, sup_cc, sup_pw, admin_tab=True)
        sam.tap_text(r"Equipos", fallback=(427, 2177), wait=1.0)
        sam.tap_text(r"Personal", fallback=(418, 328), wait=0.8)
        sam.tap_text(r"^Nuevo$", fallback=(910, 685), wait=1.0)
        sam.assert_visible(r"DATOS PERSONALES Y ACCESO")
        sam.type_edittext_batch([(0, op_name), (1, op_cc), (2, op_pw), (3, op_pw)])
        sam.dismiss_kb()
        sam.tap_text(r"^Guardar$", fallback=(950, 180), wait=1.8)
        sam.assert_visible(op_name)
        print("[PASS] Samsung Fase 2 completada", flush=True)

        synced = wait_backend_has_worker(op_cc, timeout=15.0)
        print(f"[BACKEND SYNC] Operario {op_cc} en /api/v1/sync/state = {synced}", flush=True)
        assert synced, f"El operario {op_cc} no llegó al backend /api/v1/sync/state"

        print(f"[OPPO · FASE 3] Operario {op_name} ({op_cc}) inicia sesión sincronizado", flush=True)
        login_as(opp, op_cc, op_pw, admin_tab=False)
        if opp.find_node(r"Mientras la app", timeout=3.0):
            opp.tap_text(r"Mientras la app", fallback=(540, 1940), wait=1.0)
        opp.assert_visible(op_name, timeout=15.0)
        print(f"[PASS] OPPO sincronizado y listo para marcar Entrada en {time.time() - t0:.1f}s", flush=True)
        print(f"CREDENCIALES: SUP={sup_cc}/{sup_pw} | OP={op_cc}/{op_pw}", flush=True)
        print(f"VIDEOS: {VID_SAM} | {VID_OPPO}", flush=True)
        return 0
    finally:
        sam.stop_recording()
        opp.stop_recording()


if __name__ == "__main__":
    sys.exit(main())
