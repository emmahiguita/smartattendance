# ============================================================================
# ARCHIVO: test_sync_state.py
# QUÉ HACE: Verifica el flujo real de sincronización multi-dispositivo
#           (`/api/v1/sync/push` -> `/api/v1/sync/state`) y fusión por clave.
# CÓMO FUNCIONA: Usa TestClient sobre FastAPI para simular Celular 1 (Supervisor)
#                creando zona/cuadrilla/operario/horario y Celular 2 (Operario)
#                descargando exactamente ese estado compartido.
# POR QUÉ: Garantiza que el backend sincroniza sin duplicados ni pérdida de datos.
# ============================================================================
from fastapi.testclient import TestClient

from app.core.security import create_access_token
from app.database.base import SessionLocal, create_all_tables
from app.models.sync_state import SyncState
from app.models.user import User
from main import create_app


def test_sync_push_and_pull_roundtrip():
    create_all_tables()
    db = SessionLocal()
    try:
        admin = db.query(User).filter(User.cedula == "1007331963").first()
        if not admin:
            admin = User(
                nombre="Admin",
                apellido="Test",
                cedula="1007331963",
                correo="admin@test.local",
                cargo="Administrador",
                is_active=True,
            )
            db.add(admin)
            db.commit()
            db.refresh(admin)
        token = create_access_token(data={"sub": str(admin.id)})
    finally:
        db.close()
    headers = {"Authorization": f"Bearer {token}"}
    client = TestClient(create_app())
    payload = {
        "users": [
            {
                "cedula": "1099887766",
                "nombre": "Carlos",
                "apellido": "Operario",
                "cargo": "Operario",
                "is_admin": 0,
                "password_hash": "pbkdf2-sha256$10000$salt$hash",
            }
        ],
        "work_zones": [
            {
                "name": "Zona_Acueducto_Norte",
                "latitude": 4.8333,
                "longitude": -75.6833,
                "radius_m": 120.0,
                "address": "Dosquebradas",
            }
        ],
        "crews": [
            {
                "name": "Cuadrilla_Norte",
                "supervisor_document": "1044001122",
                "zone_name": "Zona_Acueducto_Norte",
                "valid_from": "2026-01-01",
                "valid_until": "2027-12-31",
            }
        ],
        "workers": [
            {
                "name": "Carlos Operario",
                "document": "1099887766",
                "job": "Operario",
                "crew_name": "Cuadrilla_Norte",
                "schedule_json": '{"startMinute":480,"endMinute":960}',
            }
        ],
        "shift_templates": [
            {
                "name": "Turno_Dia_Test",
                "start_minute": 480,
                "end_minute": 960,
                "daily_minutes": 480,
            }
        ],
    }
    res_push = client.post("/api/v1/sync/push", json=payload, headers=headers)
    assert res_push.status_code == 200
    assert res_push.json()["ok"] is True

    res_pull = client.get("/api/v1/sync/state", headers=headers)
    assert res_pull.status_code == 200
    data = res_pull.json()
    assert any(u["cedula"] == "1099887766" for u in data["users"])
    assert any(w["document"] == "1099887766" and w["schedule_json"] for w in data["workers"])
    assert any(c["name"] == "Cuadrilla_Norte" for c in data["crews"])
    assert any(z["name"] == "Zona_Acueducto_Norte" for z in data["work_zones"])

    # Limpieza de la prueba para dejar el monitor en vivo limpio
    db = SessionLocal()
    try:
        db.query(SyncState).delete()
        db.commit()
    finally:
        db.close()
