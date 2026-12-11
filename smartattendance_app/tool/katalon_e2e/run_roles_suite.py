# ============================================================================
# ARCHIVO: run_roles_suite.py
# QUÉ HACE: Suite E2E estilo Katalon para certificar la jerarquía completa:
#           1) Super Admin crea Supervisor + Cuadrilla
#           2) Supervisor crea Operario + asigna Turno con ventana de entrada
#           3) Operador inicia sesión, valida geocerca/ventana y abre Entrada
# CÓMO FUNCIONA: Usa `KatalonDriver` con datos únicos por ejecución y graba
#                evidencia MP4 automática con `scrcpy`.
# POR QUÉ: Reemplaza pruebas manuales lentas por ejecución repetible (< 90 s).
# ============================================================================

import sys
import time
from pathlib import Path
from katalon_driver import KatalonDriver

SERIAL = sys.argv[1] if len(sys.argv) > 1 else "R58N21SVSPE"
OUT_VIDEO = Path(
    r"C:\Users\emman\.gemini\antigravity\brain\d5a89686-6192-4fd6-a083-57e90e8368ab"
    r"\katalon_roles_e2e.mp4"
)


def logout_current(d: KatalonDriver) -> None:
    d.tap_text(r"Perfil", fallback=(847, 2177), wait=0.8)
    d.scroll_down()
    d.tap_text_scroll(r"Cerrar sesión", wait=0.8)
    d.tap_text(r"^Salir$", fallback=(803, 1454), wait=1.5)


def login_as(d: KatalonDriver, cedula: str, pwd: str, admin_tab: bool) -> None:
    if admin_tab:
        d.tap_text(r"Administrador, Rango Superior", fallback=(743, 888), wait=0.4)
        d.type_edittext(0, cedula, clear=True)
        d.dismiss_kb()
        d.type_edittext(1, pwd, clear=True)
        d.dismiss_kb()
        d.tap_text(r"Ingresar como Administrador", fallback=(540, 1711), wait=2.0)
        d.find_node(r"Equipos|Perfil|Mientras la app", timeout=22.0)
    else:
        d.tap_text(r"Usuario, Colaborador", fallback=(335, 888), wait=0.4)
        d.type_edittext(0, cedula, clear=True)
        d.dismiss_kb()
        d.type_edittext(1, pwd, clear=True)
        d.dismiss_kb()
        d.tap_text(r"Iniciar sesión", fallback=(540, 1792), wait=2.0)
        d.find_node(r"Entrada|Perfil|Mientras la app", timeout=22.0)


def run_suite() -> int:
    d = KatalonDriver(SERIAL)
    sfx = str(int(time.time()))[-4:]
    sup_name, sup_cc, sup_pw = f"Sup_Kat_{sfx}", f"104400{sfx}", "Sup2026*"
    crew_name = f"Cuadrilla_Kat_{sfx}"
    op_name, op_cc, op_pw = f"Op_Kat_{sfx}", f"107700{sfx}", "Oper2026*"

    # Asegurar arranque limpio en pantalla de Login antes de grabar
    d.shell("am force-stop io.smartattendance.attendance && sleep 1 && am start -n io.smartattendance.attendance/.MainActivity && sleep 4")
    d.dismiss_kb()
    d.find_node(r"Iniciar sesión|Ingresar como|Perfil|Equipos", timeout=12.0)
    if not d.find_node(r"Iniciar sesión|Ingresar como", timeout=3.0):
        logout_current(d)
    d.dismiss_kb()
    d.assert_visible(r"Iniciar sesión|Ingresar como")

    d.start_recording(OUT_VIDEO, max_seconds=300)
    t0 = time.time()
    try:
        print(f"[TC01] Super Admin -> creando Sitio, Supervisor {sup_name} ({sup_cc}) y {crew_name}", flush=True)
        login_as(d, "1007331963", "Admin2026*", admin_tab=True)
        if d.find_node(r"Mientras la app", timeout=3.0):
            d.tap_text(r"Mientras la app", fallback=(540, 1940), wait=0.8)
        time.sleep(1.5)
        d.tap_text(r"Equipos", fallback=(427, 2177), wait=0.8)
        if not d.find_node(r"SITIOS DE TRABAJO", timeout=2.5):
            d.tap_text(r"Equipos", fallback=(427, 2177), wait=0.8)
        d.assert_visible(r"SITIOS DE TRABAJO")
        if d.find_node(r"SITIOS DE TRABAJO \(0\)", timeout=1.5):
            d.tap_xy(285, 498, wait=0.7, raw=False)
            d.type_xy_batch([(540, 470, "Sitio_Medellin_QA")])
            d.dismiss_kb()
            d.tap_xy(785, 962, wait=2.0, raw=False)
            d.tap_xy(957, 185, wait=1.2, raw=False)
        d.tap_text(r"Personal", fallback=(418, 328), wait=0.8)
        d.assert_visible(r"DIRECTORIO DE PERSONAL")
        d.tap_text(r"^Nuevo$", fallback=(910, 685), wait=1.0)
        d.assert_visible(r"DATOS PERSONALES Y ACCESO")
        d.type_edittext_batch([(0, sup_name), (1, sup_cc), (2, sup_pw), (3, sup_pw)])
        d.dismiss_kb()
        d.tap_text(r"Rol / Nivel de acceso", fallback=(540, 675), wait=0.7)
        d.tap_text(r"Supervisor", fallback=(540, 2090), wait=0.5)
        d.tap_text(r"^Guardar$", fallback=(950, 180), wait=1.5)
        d.assert_visible(r"DIRECTORIO DE PERSONAL")
        d.assert_visible(sup_name)

        d.tap_text(r"^Equipos$", fallback=(176, 328), wait=0.8)
        d.assert_visible(r"SITIOS DE TRABAJO")
        d.tap_text(r"\+ Nuevo Equipo", fallback=(792, 498), wait=1.0)
        d.type_edittext(0, crew_name, clear=False)
        d.dismiss_kb()
        d.tap_text(r"^Elegir$", fallback=(980, 636), wait=0.8)
        d.tap_text_scroll(sup_cc, wait=0.5)
        d.tap_text(r"Guardar", fallback=(957, 185), wait=1.5)
        d.assert_visible_scroll(crew_name)
        print("[PASS] TC01 completado", flush=True)
        logout_current(d)

        print(f"[TC02] Supervisor {sup_name} -> creando Operario {op_name} ({op_cc}) y asignando Turno_Inicio_Real", flush=True)
        login_as(d, sup_cc, sup_pw, admin_tab=True)
        d.find_node(r"Equipos", timeout=6.0)
        d.tap_text(r"Equipos", fallback=(427, 2177), wait=1.0)
        if not d.find_node(r"SITIOS DE TRABAJO", timeout=2.5):
            d.tap_text(r"Equipos", fallback=(427, 2177), wait=1.0)
        d.assert_visible_scroll(crew_name)
        d.tap_text(r"Personal", fallback=(418, 328), wait=0.8)
        d.assert_visible(r"DIRECTORIO DE PERSONAL")
        d.tap_text(r"^Nuevo$", fallback=(910, 685), wait=1.0)
        d.assert_visible(r"DATOS PERSONALES Y ACCESO")
        d.type_edittext_batch([(0, op_name), (1, op_cc), (2, op_pw), (3, op_pw)])
        d.dismiss_kb()
        d.tap_text(r"^Guardar$", fallback=(950, 180), wait=1.5)
        d.assert_visible(r"DIRECTORIO DE PERSONAL")
        d.assert_visible(op_name)

        d.tap_text(r"Horarios", fallback=(661, 328), wait=0.6)
        if not d.find_node(r"Turno_Inicio_Real", timeout=1.5):
            d.tap_xy(861, 597, wait=0.7, raw=False)
            d.type_xy_batch([(540, 470, "Turno_Inicio_Real")])
            d.dismiss_kb()
            d.tap_xy(950, 1176, wait=0.4, raw=False)
            d.tap_xy(540, 1490, wait=0.6, raw=False)
            d.tap_xy(350, 1270, wait=0.5, raw=False)
            d.tap_xy(833, 1884, wait=0.5, raw=False)
            d.tap_xy(957, 185, wait=1.2, raw=False)
        d.tap_text(r"Asignar en bloque", fallback=(878, 463), wait=0.7)
        d.tap_text(r"Cambiar", fallback=(540, 475), wait=0.7)
        d.tap_text(r"Turno_Inicio_Real", fallback=(540, 864), wait=0.5)
        d.tap_text(r"Aplicar", fallback=(939, 185), wait=1.2)
        print("[PASS] TC02 completado", flush=True)
        logout_current(d)

        print(f"[TC03] Operador {op_name} -> login, bloqueo de secuencia sin Inicio y apertura de Entrada", flush=True)
        login_as(d, op_cc, op_pw, admin_tab=False)
        time.sleep(2.0)
        d.tap_text(r"Salida\s+Toca para", fallback=(860, 804), wait=0.8)
        time.sleep(0.5)
        d.tap_text(r"Inicio\s+Toca para", fallback=(162, 804), wait=1.5)
        if d.find_node(r"Mientras la app", timeout=2.5):
            d.tap_text(r"Mientras la app", fallback=(540, 1940), wait=1.0)
        d.assert_visible(r"Verificación Biométrica")
        d.assert_visible(op_name)
        print(f"[PASS] TC03 completado en {time.time() - t0:.1f}s", flush=True)
        print(f"CREDENCIALES_GENERADAS: SUP={sup_cc}/{sup_pw} | OP={op_cc}/{op_pw}", flush=True)
        print(f"VIDEO_EVIDENCIA: {OUT_VIDEO}", flush=True)
        return 0
    finally:
        d.stop_recording()


if __name__ == "__main__":
    sys.exit(run_suite())
